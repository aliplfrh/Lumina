#include "PlayerState.h"
#include "MpvController.h"
#include "Preferences.h"

#include <QDir>
#include <QFileInfo>
#include <QMap>
#include <QUrl>
#include <algorithm>
#include <cmath>

namespace {
QString mediaPath(const QString &path)
{
    const QUrl url(path);
    return url.isLocalFile() ? url.toLocalFile() : path;
}
}

PlayerState::PlayerState(MpvController &controller, QObject *parent)
    : QObject(parent), m_controller(&controller)
{
    connect(&controller, &MpvController::fileStarted, this, &PlayerState::resetFilePresentation);
    connect(&controller, &MpvController::albumArtReady, this, &PlayerState::setArtworkUrl);
    connect(&controller, &MpvController::playbackRestarted, this, [this] {
        if (!m_audioOnly || m_artworkUrl.startsWith("data:"))
            return;
        for (const auto &track : std::as_const(m_tracks)) {
            if (track.toMap().value("albumart").toBool()) {
                m_controller->requestAlbumArt();
                break;
            }
        }
    });
    connect(&controller, &MpvController::fileLoaded, this, [this] {
        // Property notifications can arrive before or after FILE_LOADED. Read
        // the settled values as well so transitions do not depend on ordering.
        updateTrackList(m_controller->property(QStringLiteral("track-list")));
        updateMetadata(m_controller->property(QStringLiteral("metadata")));
        if (m_audioOnly) {
            const auto path = mediaPath(m_controller->property("path").toString());
            if (!path.contains("://") && QFileInfo(path).isFile()) {
                const auto cover = QFileInfo(path).dir().filePath("cover.jpg");
                if (QFileInfo(cover).isFile())
                    setArtworkUrl(QUrl::fromLocalFile(cover).toString());
            }
        }
        const QString title = m_controller->property(QStringLiteral("media-title")).toString();
        if (m_title != title) {
            m_title = title;
            emit titleChanged();
        }
    });
    connect(&controller, &MpvController::propertyChanged, this,
        [this](const QString &name, const QVariant &value) {
            if (name == "pause" && m_paused != value.toBool()) {
                m_paused = value.toBool();
                emit pausedChanged();
            } else if (name == "eof-reached") {
                const bool eof = value.toBool();
                if (m_eofReached != eof) {
                    m_eofReached = eof;
                    if (eof && m_hasMedia && (!m_prefs || m_prefs->afterPlayback() == QStringLiteral("rewind"))) {
                        m_controller->command({"set", "pause", "yes"});
                        m_controller->command({"seek", "0", "absolute+exact"});
                        if (m_position != 0.0) {
                            m_position = 0.0;
                            emit positionChanged();
                        }
                    }
                }
            } else if (name == "time-pos" && value.isValid() && m_position != value.toDouble()) {
                m_position = value.toDouble();
                emit positionChanged();
            } else if (name == "duration" && value.isValid() && m_duration != value.toDouble()) {
                m_duration = value.toDouble();
                emit durationChanged();
            } else if (name == "media-title" && m_title != value.toString()) {
                m_title = value.toString();
                emit titleChanged();
            } else if (name == "metadata") {
                updateMetadata(value);
            } else if (name == "volume" && value.isValid() && m_volume != value.toDouble()) {
                m_volume = value.toDouble();
                emit volumeChanged();
            } else if (name == "mute" && m_muted != value.toBool()) {
                m_muted = value.toBool();
                emit mutedChanged();
            } else if (name == "speed" && value.isValid() && m_speed != value.toDouble()) {
                m_speed = value.toDouble();
                emit speedChanged();
            } else if (name == "idle-active" && m_hasMedia == value.toBool()) {
                m_hasMedia = !value.toBool();
                emit hasMediaChanged();
            } else if (name == "paused-for-cache" && m_buffering != value.toBool()) {
                m_buffering = value.toBool();
                emit bufferingChanged();
            } else if (name == "playlist") {
                m_playlist = value.toList();
                for (auto &entry : m_playlist) {
                    auto item = entry.toMap();
                    const QString title = item.value("title").toString();
                    item["label"] = title.isEmpty() ? QFileInfo(mediaPath(item.value("filename").toString())).fileName() : title;
                    entry = item;
                }
                emit playlistChanged();
            } else if (name == "track-list") {
                updateTrackList(value);
            } else if (name == "video-out-params") {
                const auto params = value.toMap();
                const int width = params.value("dw").toInt();
                const int height = params.value("dh").toInt();
                if (width > 0 && height > 0 && (width != m_videoWidth || height != m_videoHeight)) {
                    m_videoWidth = width;
                    m_videoHeight = height;
                    emit videoSizeChanged();
                }
            } else if (name == "dwidth" || name == "dheight") {
                const int width = name == "dwidth" ? value.toInt() : m_videoWidth;
                const int height = name == "dheight" ? value.toInt() : m_videoHeight;
                if (width > 0 && height > 0 && (width != m_videoWidth || height != m_videoHeight)) {
                    m_videoWidth = width;
                    m_videoHeight = height;
                    emit videoSizeChanged();
                }
            }
        });
    connect(&controller, &MpvController::errorOccurred, this, [this](const QString &message) {
        m_error = message;
        emit errorChanged();
    });
}

void PlayerState::resetFilePresentation()
{
    m_haveTrackList = false;
    if (!m_tracks.isEmpty()) {
        m_tracks.clear();
        emit tracksChanged();
    }
    if (m_audioOnly) {
        m_audioOnly = false;
        emit audioOnlyChanged();
    }
    if (!m_artist.isEmpty()) {
        m_artist.clear();
        emit artistChanged();
    }
    if (!m_album.isEmpty()) {
        m_album.clear();
        emit albumChanged();
    }
    if (!m_artworkUrl.isEmpty()) {
        m_artworkUrl.clear();
        emit artworkUrlChanged();
    }
    if (!m_title.isEmpty()) {
        m_title.clear();
        emit titleChanged();
    }
    if (m_videoWidth != 0 || m_videoHeight != 0) {
        m_videoWidth = 0;
        m_videoHeight = 0;
        emit videoSizeChanged();
    }
}

void PlayerState::updateTrackList(const QVariant &value)
{
    m_haveTrackList = value.isValid();
    m_tracks = value.toList();
    bool hasAudio = false;
    bool hasRealVideo = false;
    for (auto &entry : m_tracks) {
        auto item = entry.toMap();
        const QString type = item.value(QStringLiteral("type")).toString();
        hasAudio |= type == QStringLiteral("audio");
        // mpv exposes embedded cover art as a video track too. It must not
        // make an otherwise audio-only file switch to video presentation.
        if (type == QStringLiteral("video") && !item.value(QStringLiteral("albumart")).toBool())
            hasRealVideo = true;
        QString label = item.value(QStringLiteral("title")).toString();
        if (label.isEmpty())
            label = tr("Track %1").arg(item.value(QStringLiteral("id")).toInt());
        const QString language = item.value(QStringLiteral("lang")).toString();
        if (!language.isEmpty())
            label += " · " + language;
        item[QStringLiteral("label")] = label;
        entry = item;
    }
    emit tracksChanged();
    const bool audioOnly = m_haveTrackList && hasAudio && !hasRealVideo;
    if (m_audioOnly != audioOnly) {
        m_audioOnly = audioOnly;
        emit audioOnlyChanged();
    }
}

void PlayerState::updateMetadata(const QVariant &value)
{
    const QVariantMap source = value.toMap();
    QMap<QString, QString> metadata;
    for (auto it = source.cbegin(); it != source.cend(); ++it)
        metadata.insert(it.key().toLower(), it.value().toString());
    auto firstValue = [&metadata](std::initializer_list<const char *> keys) {
        for (const char *key : keys) {
            const QString found = metadata.value(QString::fromLatin1(key)).trimmed();
            if (!found.isEmpty())
                return found;
        }
        return QString{};
    };
    const QString artist = firstValue({"artist", "album_artist", "album artist"});
    if (m_artist != artist) {
        m_artist = artist;
        emit artistChanged();
    }
    const QString album = firstValue({"album"});
    if (m_album != album) {
        m_album = album;
        emit albumChanged();
    }

}

PlayerState::PlayerState(QObject *parent) : QObject(parent), m_controller(nullptr)
{
}

void PlayerState::setPreviewPaused(bool value)
{
    if (m_paused == value) return;
    m_paused = value;
    emit pausedChanged();
}

void PlayerState::setPreviewPosition(double value)
{
    if (qFuzzyCompare(m_position, value)) return;
    m_position = value;
    emit positionChanged();
}

void PlayerState::setPreviewDuration(double value)
{
    if (qFuzzyCompare(m_duration, value)) return;
    m_duration = value;
    emit durationChanged();
}

void PlayerState::setPreviewTitle(const QString &value)
{
    if (m_title == value) return;
    m_title = value;
    emit titleChanged();
}

void PlayerState::setPreviewVolume(double value)
{
    if (qFuzzyCompare(m_volume, value)) return;
    m_volume = value;
    emit volumeChanged();
}

void PlayerState::setPreviewMuted(bool value)
{
    if (m_muted == value) return;
    m_muted = value;
    emit mutedChanged();
}

void PlayerState::setPreviewSpeed(double value)
{
    if (qFuzzyCompare(m_speed, value)) return;
    m_speed = value;
    emit speedChanged();
}

void PlayerState::setPreviewHasMedia(bool value)
{
    if (m_hasMedia == value) return;
    m_hasMedia = value;
    emit hasMediaChanged();
}

void PlayerState::setPreviewBuffering(bool value)
{
    if (m_buffering == value) return;
    m_buffering = value;
    emit bufferingChanged();
}

void PlayerState::setPreviewPlaylist(const QVariantList &value)
{
    m_playlist = value;
    emit playlistChanged();
}

void PlayerState::setPreviewTracks(const QVariantList &value)
{
    m_tracks = value;
    emit tracksChanged();
}

void PlayerState::setPreviewVideoSize(int width, int height)
{
    if (width <= 0 || height <= 0 || (width == m_videoWidth && height == m_videoHeight))
        return;
    m_videoWidth = width;
    m_videoHeight = height;
    emit videoSizeChanged();
}

double PlayerState::videoAspect() const
{
    if (m_videoWidth <= 0 || m_videoHeight <= 0)
        return 16.0 / 9.0;
    return static_cast<double>(m_videoWidth) / static_cast<double>(m_videoHeight);
}

void PlayerState::setArtworkUrl(const QString &url)
{
    if (m_artworkUrl == url)
        return;
    m_artworkUrl = url;
    emit artworkUrlChanged();
}

void PlayerState::togglePause()
{
    if (!m_controller)
        return;
    if (m_eofReached && m_paused) {
        m_controller->command({"seek", "0", "absolute+exact"});
        m_controller->command({"set", "pause", "no"});
    } else {
        m_controller->command({"cycle", "pause"});
    }
}

void PlayerState::setPreferences(Preferences *prefs)
{
    m_prefs = prefs;
    if (m_controller && m_prefs) {
        connect(m_controller, &MpvController::eofReached, this, [this] {
            if (m_prefs && m_prefs->afterPlayback() == QStringLiteral("quit")) {
                const QVariant pos = m_controller->property(QStringLiteral("playlist-pos"));
                const QVariant count = m_controller->property(QStringLiteral("playlist-count"));
                if (!pos.isValid() || pos.toInt() < 0 || pos.toInt() + 1 >= count.toInt())
                    emit quitAfterPlaybackRequested();
            }
        });
    }
}

void PlayerState::openFile(const QString &path)
{
    m_error.clear();
    m_eofReached = false;
    emit errorChanged();
    if (m_prefs && !path.trimmed().isEmpty())
        m_prefs->addRecentFile(mediaPath(path));
    if (m_controller) {
        if (m_prefs)
            m_controller->setProperty(QStringLiteral("pause"),
                                      m_prefs->pauseOnOpen() ? QStringLiteral("yes") : QStringLiteral("no"));
        m_controller->openFile(path);
    }
}

void PlayerState::openFiles(const QStringList &paths)
{
    if (paths.isEmpty())
        return;
    openFile(paths.first());
    if (!m_controller)
        return;
    for (qsizetype i = 1; i < paths.size(); ++i)
        m_controller->command({"loadfile", mediaPath(paths[i]), "append"});
}

void PlayerState::enqueueFiles(const QStringList &paths)
{
    if (paths.isEmpty())
        return;
    if (!m_hasMedia) {
        openFiles(paths);
        return;
    }
    if (!m_controller)
        return;
    for (const QString &path : paths) {
        if (m_prefs && !path.trimmed().isEmpty())
            m_prefs->addRecentFile(mediaPath(path));
        m_controller->command({"loadfile", mediaPath(path), "append-play"});
    }
    emit osdRequested(QStringLiteral("info"),
                      paths.size() == 1 ? tr("Added to playlist")
                                        : tr("Added %1 items to playlist").arg(paths.size()),
                      -1.0, -1.0);
}

void PlayerState::seek(double seconds, bool exact)
{
    if (!m_controller || !std::isfinite(seconds) || m_duration <= 0)
        return;
    const double position = std::clamp(seconds, 0.0, m_duration);
    m_controller->command({"seek", QString::number(position, 'f', 3),
                           exact ? "absolute+exact" : "absolute+keyframes"});
}

void PlayerState::seekRelative(double seconds)
{
    if (std::isfinite(seconds) && m_hasMedia) {
        if (m_controller)
            m_controller->command({"seek", QString::number(seconds), "relative+exact"});
        const double target = std::clamp(m_position + seconds, 0.0, m_duration);
        const QString formatted = formatTime(target);
        emit osdRequested(seconds >= 0 ? QStringLiteral("seek-forward") : QStringLiteral("seek-back"),
                          formatted, target, m_duration);
        emit toastRequested(formatted);
    }
}

void PlayerState::setVolume(double volume)
{
    if (!std::isfinite(volume))
        return;
    const double maxVol = m_prefs ? static_cast<double>(m_prefs->maxVolume()) : 100.0;
    const auto bounded = std::clamp(volume, 0.0, maxVol);
    if (m_controller)
        m_controller->command({"set", "volume", QString::number(bounded)});
    if (m_prefs)
        m_prefs->setLastVolume(qRound(bounded));
    emit osdRequested(QStringLiteral("volume"), tr("%1%").arg(qRound(bounded)), bounded, maxVol);
    emit toastRequested(tr("Volume %1%").arg(qRound(bounded)));
}

void PlayerState::toggleMute()
{
    const bool willMute = !m_muted;
    if (m_controller)
        m_controller->command({"cycle", "mute"});
    const double maxVol = m_prefs ? static_cast<double>(m_prefs->maxVolume()) : 100.0;
    const QString msg = willMute ? tr("Muted") : tr("%1%").arg(qRound(m_volume));
    emit osdRequested(QStringLiteral("mute"), msg, willMute ? 0.0 : m_volume, maxVol);
    emit toastRequested(willMute ? tr("Muted") : tr("Sound on"));
}

void PlayerState::setSpeed(double speed)
{
    if (!std::isfinite(speed))
        return;
    const auto bounded = std::clamp(speed, 0.25, 4.0);
    if (m_controller)
        m_controller->command({"set", "speed", QString::number(bounded)});
    emit osdRequested(QStringLiteral("speed"), tr("%1×").arg(bounded), bounded, 4.0);
    emit toastRequested(tr("Speed %1×").arg(bounded));
}

void PlayerState::playIndex(int index)
{
    if (m_controller && index >= 0 && index < m_playlist.size())
        m_controller->command({"set", "playlist-pos", QString::number(index)});
}

void PlayerState::removeIndex(int index)
{
    if (m_controller && index >= 0 && index < m_playlist.size())
        m_controller->command({"playlist-remove", QString::number(index)});
}

void PlayerState::nextFile(bool previous)
{
    if (m_controller && m_playlist.size() > 1)
        m_controller->command({previous ? "playlist-prev" : "playlist-next", "weak"});
}

void PlayerState::selectTrack(const QString &type, int id)
{
    if (type != "audio" && type != "sub")
        return;
    if (m_controller)
        m_controller->command({"set", type == "audio" ? "aid" : "sid",
                               id < 0 ? "no" : QString::number(id)});
    const QString msg = type == "audio" ? tr("Audio track changed") : tr("Subtitle track changed");
    emit osdRequested(QStringLiteral("info"), msg, -1.0, -1.0);
    emit toastRequested(msg);
}

void PlayerState::addSubtitle(const QString &path)
{
    if (m_controller && m_hasMedia)
        m_controller->command({"sub-add", mediaPath(path), "select"});
}

void PlayerState::frameStep(bool backwards)
{
    if (m_controller && m_hasMedia)
        m_controller->command({backwards ? "frame-back-step" : "frame-step"});
}

void PlayerState::screenshot()
{
    if (!m_controller || !m_hasMedia)
        return;
    const bool includeSubs = !m_prefs || m_prefs->screenshotIncludeSubtitles();
    m_controller->command({QStringLiteral("screenshot"),
                           includeSubs ? QStringLiteral("subtitles") : QStringLiteral("video")});
    emit osdRequested(QStringLiteral("screenshot"), tr("Screenshot saved"), -1.0, -1.0);
    emit toastRequested(tr("Screenshot saved"));
}

void PlayerState::clearWatchLater()
{
    if (!m_prefs)
        return;
    QDir dir(m_prefs->watchLaterDir());
    if (dir.exists()) {
        for (const QFileInfo &entry : dir.entryInfoList(QDir::Files | QDir::NoDotAndDotDot))
            QFile::remove(entry.absoluteFilePath());
    }
    emit osdRequested(QStringLiteral("info"), tr("Saved playback positions cleared"), -1.0, -1.0);
    emit toastRequested(tr("Saved playback positions cleared"));
}

void PlayerState::setProperty(const QString &name, const QString &value)
{
    if (m_controller && !name.isEmpty())
        m_controller->setProperty(name, value);
}

QString PlayerState::formatTime(double seconds)
{
    if (!std::isfinite(seconds) || seconds < 0)
        seconds = 0;
    const auto total = static_cast<qint64>(std::min(seconds, 359999999.0));
    const auto minutes = (total / 60) % 60;
    const auto remainder = total % 60;
    const auto tail = QString("%1:%2").arg(minutes, 2, 10, QChar('0')).arg(remainder, 2, 10, QChar('0'));
    return total >= 3600 ? QString::number(total / 3600) + ":" + tail : tail;
}
