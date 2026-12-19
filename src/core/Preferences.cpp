#include "Preferences.h"

#include "MpvController.h"

#include <QDir>
#include <QFileInfo>
#include <QSettings>
#include <QStandardPaths>
#include <QUrl>
#include <QVariantMap>
#include <algorithm>
#include <cmath>

namespace {
bool validOscPosition(const QString &position)
{
    return position == "bottom" || position == "top" || position == "docked";
}

QString cleanFolderPath(const QString &raw)
{
    if (raw.isEmpty())
        return {};
    if (raw.startsWith(QStringLiteral("file:"), Qt::CaseInsensitive))
        return QUrl(raw).toLocalFile();
    return raw;
}

QString defaultConfigPath()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    QDir().mkpath(dir);
    return dir + QStringLiteral("/preferences.ini");
}

QString defaultWatchLaterPath()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                        + QStringLiteral("/watch_later");
    QDir().mkpath(dir);
    return dir;
}

} // namespace

Preferences::Preferences(QObject *parent, const QString &storagePath, bool ephemeral)
    : QObject(parent)
    , m_watchLaterDir(defaultWatchLaterPath())
{
    if (!ephemeral) {
        const QString path = storagePath.isEmpty() ? defaultConfigPath() : storagePath;
        m_settings = new QSettings(path, QSettings::IniFormat, this);
        load();
    }
}

Preferences::~Preferences() = default;

void Preferences::save(const QString &key, const QVariant &value)
{
    if (!m_settings)
        return;
    m_settings->setValue(key, value);
    m_settings->sync();
}

void Preferences::load()
{
    if (!m_settings)
        return;

    m_resumeBehavior = m_settings->value("general/resumeBehavior", m_resumeBehavior).toString();
    m_pauseOnOpen = m_settings->value("general/pauseOnOpen", m_pauseOnOpen).toBool();
    m_autoLoadSiblings = m_settings->value("general/autoLoadSiblings", m_autoLoadSiblings).toBool();
    m_afterPlayback = m_settings->value("general/afterPlayback", m_afterPlayback).toString();
    m_singleInstance = m_settings->value("general/singleInstance", m_singleInstance).toBool();
    m_singleInstanceAction = m_settings->value("general/singleInstanceAction", m_singleInstanceAction).toString();
    if (m_singleInstanceAction != QStringLiteral("replace") && m_singleInstanceAction != QStringLiteral("append"))
        m_singleInstanceAction = QStringLiteral("replace");
    m_defaultPromptDismissed = m_settings->value("general/defaultPromptDismissed", m_defaultPromptDismissed).toBool();
    m_screenshotFolder = m_settings->value("general/screenshotFolder", m_screenshotFolder).toString();
    m_screenshotFormat = m_settings->value("general/screenshotFormat", m_screenshotFormat).toString();
    m_screenshotIncludeSubtitles = m_settings->value("general/screenshotIncludeSubtitles", m_screenshotIncludeSubtitles).toBool();

    m_resizeOnOpen = m_settings->value("interface/resizeOnOpen", m_resizeOnOpen).toString();
    m_animateWindowResize = m_settings->value("interface/animateWindowResize", m_animateWindowResize).toBool();
    m_lockAspect = m_settings->value("interface/lockAspect", m_lockAspect).toBool();
    m_stayOnTop = m_settings->value("interface/stayOnTop", m_stayOnTop).toBool();
    const auto position = m_settings->value("interface/oscPosition").toString();
    if (validOscPosition(position))
        m_oscPosition = position;
    m_autoMusicMode = m_settings->value("interface/autoMusicMode", m_autoMusicMode).toBool();
    m_autoHideSeconds = std::clamp(m_settings->value("interface/autoHideSeconds", m_autoHideSeconds).toDouble(), 0.5, 10.0);
    m_showRemaining = m_settings->value("interface/showRemaining", m_showRemaining).toBool();
    m_blurBackground = m_settings->value("interface/blurBackground", m_blurBackground).toBool();
    m_reduceEffects = m_settings->value("interface/reduceEffects", m_reduceEffects).toBool();

    m_hwdec = m_settings->value("video/hwdec", m_hwdec).toString();
    m_deinterlace = m_settings->value("video/deinterlace", m_deinterlace).toString();
    m_videoSync = m_settings->value("video/videoSync", m_videoSync).toString();
    m_interpolation = m_settings->value("video/interpolation", m_interpolation).toBool();
    m_toneMapping = m_settings->value("video/toneMapping", m_toneMapping).toString();

    m_maxVolume = std::clamp(m_settings->value("audio/maxVolume", m_maxVolume).toInt(), 100, 200);
    m_rememberVolume = m_settings->value("audio/rememberVolume", m_rememberVolume).toBool();
    m_lastVolume = std::clamp(m_settings->value("audio/lastVolume", m_lastVolume).toInt(), 0, m_maxVolume);
    m_initialVolume = std::clamp(m_settings->value("audio/initialVolume", m_initialVolume).toInt(), 0, 100);
    m_muteOnStart = m_settings->value("audio/muteOnStart", m_muteOnStart).toBool();
    m_audioPitchCorrection = m_settings->value("audio/audioPitchCorrection", m_audioPitchCorrection).toBool();
    m_preferredAudioLanguage = m_settings->value("audio/preferredAudioLanguage", m_preferredAudioLanguage).toString();

    m_autoLoadSubtitles = m_settings->value("subtitles/autoLoadSubtitles", m_autoLoadSubtitles).toString();
    m_preferredSubtitleLanguage = m_settings->value("subtitles/preferredSubtitleLanguage", m_preferredSubtitleLanguage).toString();
    m_subtitleFont = m_settings->value("subtitles/subtitleFont", m_subtitleFont).toString();
    m_subtitleSize = std::clamp(m_settings->value("subtitles/subtitleSize", m_subtitleSize).toInt(), 16, 96);
    m_subtitleColor = m_settings->value("subtitles/subtitleColor", m_subtitleColor).toString();
    m_subtitleBorder = m_settings->value("subtitles/subtitleBorder", m_subtitleBorder).toString();
    m_subtitlePosition = std::clamp(m_settings->value("subtitles/subtitlePosition", m_subtitlePosition).toInt(), 0, 100);

    m_cacheEnabled = m_settings->value("network/cacheEnabled", m_cacheEnabled).toBool();
    m_cacheSeconds = std::clamp(m_settings->value("network/cacheSeconds", m_cacheSeconds).toInt(), 5, 600);
    m_demuxerMaxMb = std::clamp(m_settings->value("network/demuxerMaxMb", m_demuxerMaxMb).toInt(), 32, 512);

    m_arrowSeek = std::clamp(m_settings->value("controls/arrowSeek", m_arrowSeek).toInt(), 1, 60);
    m_shiftSeek = std::clamp(m_settings->value("controls/shiftSeek", m_shiftSeek).toInt(), 1, 60);
    m_speedStep = std::clamp(m_settings->value("controls/speedStep", m_speedStep).toDouble(), 0.05, 1.0);
    m_volumeStep = std::clamp(m_settings->value("controls/volumeStep", m_volumeStep).toInt(), 1, 20);
    m_clickToPause = m_settings->value("controls/clickToPause", m_clickToPause).toBool();
    m_doubleClickFullscreen = m_settings->value("controls/doubleClickFullscreen", m_doubleClickFullscreen).toBool();
    m_scrollAction = m_settings->value("controls/scrollAction", m_scrollAction).toString();

    m_mpvLogLevel = m_settings->value("advanced/mpvLogLevel", m_mpvLogLevel).toString();
    m_extraMpvOptions = m_settings->value("advanced/extraMpvOptions", m_extraMpvOptions).toString();

    m_recentPaths = m_settings->value("history/recentFiles").toStringList();
}

// --- General ---

void Preferences::setResumeBehavior(const QString &v)
{
    if (m_resumeBehavior == v) return;
    m_resumeBehavior = v;
    save("general/resumeBehavior", v);
    emit resumeBehaviorChanged();
}

void Preferences::setPauseOnOpen(bool v)
{
    if (m_pauseOnOpen == v) return;
    m_pauseOnOpen = v;
    save("general/pauseOnOpen", v);
    emit pauseOnOpenChanged();
}

void Preferences::setAutoLoadSiblings(bool v)
{
    if (m_autoLoadSiblings == v) return;
    m_autoLoadSiblings = v;
    save("general/autoLoadSiblings", v);
    emit autoLoadSiblingsChanged();
}

void Preferences::setAfterPlayback(const QString &v)
{
    if (m_afterPlayback == v) return;
    m_afterPlayback = v;
    save("general/afterPlayback", v);
    emit afterPlaybackChanged();
}

void Preferences::setSingleInstance(bool v)
{
    if (m_singleInstance == v) return;
    m_singleInstance = v;
    save("general/singleInstance", v);
    emit singleInstanceChanged();
}

void Preferences::setSingleInstanceAction(const QString &v)
{
    const QString cleaned = (v == QStringLiteral("append")) ? QStringLiteral("append") : QStringLiteral("replace");
    if (m_singleInstanceAction == cleaned) return;
    m_singleInstanceAction = cleaned;
    save("general/singleInstanceAction", cleaned);
    emit singleInstanceActionChanged();
}

void Preferences::setDefaultPromptDismissed(bool v)
{
    if (m_defaultPromptDismissed == v) return;
    m_defaultPromptDismissed = v;
    save("general/defaultPromptDismissed", v);
    emit defaultPromptDismissedChanged();
}

void Preferences::setScreenshotFolder(const QString &v)
{
    const QString cleaned = cleanFolderPath(v);
    if (m_screenshotFolder == cleaned) return;
    m_screenshotFolder = cleaned;
    save("general/screenshotFolder", cleaned);
    emit screenshotFolderChanged();
}

void Preferences::setScreenshotFormat(const QString &v)
{
    if (m_screenshotFormat == v) return;
    m_screenshotFormat = v;
    save("general/screenshotFormat", v);
    emit screenshotFormatChanged();
}

void Preferences::setScreenshotIncludeSubtitles(bool v)
{
    if (m_screenshotIncludeSubtitles == v) return;
    m_screenshotIncludeSubtitles = v;
    save("general/screenshotIncludeSubtitles", v);
    emit screenshotIncludeSubtitlesChanged();
}

// --- Interface ---

void Preferences::setResizeOnOpen(const QString &v)
{
    if (m_resizeOnOpen == v) return;
    m_resizeOnOpen = v;
    save("interface/resizeOnOpen", v);
    emit resizeOnOpenChanged();
}

void Preferences::setAnimateWindowResize(bool v)
{
    if (m_animateWindowResize == v) return;
    m_animateWindowResize = v;
    save("interface/animateWindowResize", v);
    emit animateWindowResizeChanged();
}

void Preferences::setLockAspect(bool v)
{
    if (m_lockAspect == v) return;
    m_lockAspect = v;
    save("interface/lockAspect", v);
    emit lockAspectChanged();
}

void Preferences::setStayOnTop(bool v)
{
    if (m_stayOnTop == v) return;
    m_stayOnTop = v;
    save("interface/stayOnTop", v);
    emit stayOnTopChanged();
}

void Preferences::setOscPosition(const QString &v)
{
    if (!validOscPosition(v) || m_oscPosition == v) return;
    m_oscPosition = v;
    save("interface/oscPosition", v);
    emit oscPositionChanged();
}

void Preferences::setAutoMusicMode(bool v)
{
    if (m_autoMusicMode == v) return;
    m_autoMusicMode = v;
    save("interface/autoMusicMode", v);
    emit autoMusicModeChanged();
}

void Preferences::setAutoHideSeconds(double v)
{
    v = std::clamp(std::round(v * 10.0) / 10.0, 0.5, 10.0);
    if (std::abs(m_autoHideSeconds - v) < 1e-6) return;
    m_autoHideSeconds = v;
    save("interface/autoHideSeconds", v);
    emit autoHideSecondsChanged();
}

void Preferences::setShowRemaining(bool v)
{
    if (m_showRemaining == v) return;
    m_showRemaining = v;
    save("interface/showRemaining", v);
    emit showRemainingChanged();
}

void Preferences::setBlurBackground(bool v)
{
    if (m_blurBackground == v) return;
    m_blurBackground = v;
    save("interface/blurBackground", v);
    emit blurBackgroundChanged();
}

void Preferences::setReduceEffects(bool v)
{
    if (m_reduceEffects == v) return;
    m_reduceEffects = v;
    save("interface/reduceEffects", v);
    emit reduceEffectsChanged();
}

// --- Video ---

void Preferences::setHwdec(const QString &v)
{
    if (m_hwdec == v) return;
    m_hwdec = v;
    save("video/hwdec", v);
    emit hwdecChanged();
}

void Preferences::setDeinterlace(const QString &v)
{
    if (m_deinterlace == v) return;
    m_deinterlace = v;
    save("video/deinterlace", v);
    emit deinterlaceChanged();
}

void Preferences::setVideoSync(const QString &v)
{
    if (m_videoSync == v) return;
    m_videoSync = v;
    save("video/videoSync", v);
    emit videoSyncChanged();
}

void Preferences::setInterpolation(bool v)
{
    if (m_interpolation == v) return;
    m_interpolation = v;
    save("video/interpolation", v);
    emit interpolationChanged();
}

void Preferences::setToneMapping(const QString &v)
{
    if (m_toneMapping == v) return;
    m_toneMapping = v;
    save("video/toneMapping", v);
    emit toneMappingChanged();
}

// --- Audio ---

void Preferences::setMaxVolume(int v)
{
    v = std::clamp(v, 100, 200);
    if (m_maxVolume == v) return;
    m_maxVolume = v;
    save("audio/maxVolume", v);
    emit maxVolumeChanged();
}

void Preferences::setRememberVolume(bool v)
{
    if (m_rememberVolume == v) return;
    m_rememberVolume = v;
    save("audio/rememberVolume", v);
    emit rememberVolumeChanged();
}

void Preferences::setLastVolume(int v)
{
    v = std::clamp(v, 0, m_maxVolume);
    if (m_lastVolume == v) return;
    m_lastVolume = v;
    save("audio/lastVolume", v);
    emit lastVolumeChanged();
}

void Preferences::setInitialVolume(int v)
{
    v = std::clamp(v, 0, 100);
    if (m_initialVolume == v) return;
    m_initialVolume = v;
    save("audio/initialVolume", v);
    emit initialVolumeChanged();
}

void Preferences::setMuteOnStart(bool v)
{
    if (m_muteOnStart == v) return;
    m_muteOnStart = v;
    save("audio/muteOnStart", v);
    emit muteOnStartChanged();
}

void Preferences::setAudioPitchCorrection(bool v)
{
    if (m_audioPitchCorrection == v) return;
    m_audioPitchCorrection = v;
    save("audio/audioPitchCorrection", v);
    emit audioPitchCorrectionChanged();
}

void Preferences::setPreferredAudioLanguage(const QString &v)
{
    const QString trimmed = v.trimmed();
    if (m_preferredAudioLanguage == trimmed) return;
    m_preferredAudioLanguage = trimmed;
    save("audio/preferredAudioLanguage", trimmed);
    emit preferredAudioLanguageChanged();
}

// --- Subtitles ---

void Preferences::setAutoLoadSubtitles(const QString &v)
{
    if (m_autoLoadSubtitles == v) return;
    m_autoLoadSubtitles = v;
    save("subtitles/autoLoadSubtitles", v);
    emit autoLoadSubtitlesChanged();
}

void Preferences::setPreferredSubtitleLanguage(const QString &v)
{
    const QString trimmed = v.trimmed();
    if (m_preferredSubtitleLanguage == trimmed) return;
    m_preferredSubtitleLanguage = trimmed;
    save("subtitles/preferredSubtitleLanguage", trimmed);
    emit preferredSubtitleLanguageChanged();
}

void Preferences::setSubtitleFont(const QString &v)
{
    if (m_subtitleFont == v) return;
    m_subtitleFont = v;
    save("subtitles/subtitleFont", v);
    emit subtitleFontChanged();
}

void Preferences::setSubtitleSize(int v)
{
    v = std::clamp(v, 16, 96);
    if (m_subtitleSize == v) return;
    m_subtitleSize = v;
    save("subtitles/subtitleSize", v);
    emit subtitleSizeChanged();
}

void Preferences::setSubtitleColor(const QString &v)
{
    if (m_subtitleColor == v) return;
    m_subtitleColor = v;
    save("subtitles/subtitleColor", v);
    emit subtitleColorChanged();
}

void Preferences::setSubtitleBorder(const QString &v)
{
    if (m_subtitleBorder == v) return;
    m_subtitleBorder = v;
    save("subtitles/subtitleBorder", v);
    emit subtitleBorderChanged();
}

void Preferences::setSubtitlePosition(int v)
{
    v = std::clamp(v, 0, 100);
    if (m_subtitlePosition == v) return;
    m_subtitlePosition = v;
    save("subtitles/subtitlePosition", v);
    emit subtitlePositionChanged();
}

// --- Network ---

void Preferences::setCacheEnabled(bool v)
{
    if (m_cacheEnabled == v) return;
    m_cacheEnabled = v;
    save("network/cacheEnabled", v);
    emit cacheEnabledChanged();
}

void Preferences::setCacheSeconds(int v)
{
    v = std::clamp(v, 5, 600);
    if (m_cacheSeconds == v) return;
    m_cacheSeconds = v;
    save("network/cacheSeconds", v);
    emit cacheSecondsChanged();
}

void Preferences::setDemuxerMaxMb(int v)
{
    v = std::clamp(v, 32, 512);
    if (m_demuxerMaxMb == v) return;
    m_demuxerMaxMb = v;
    save("network/demuxerMaxMb", v);
    emit demuxerMaxMbChanged();
}

// --- Controls ---

void Preferences::setArrowSeek(int v)
{
    v = std::clamp(v, 1, 60);
    if (m_arrowSeek == v) return;
    m_arrowSeek = v;
    save("controls/arrowSeek", v);
    emit arrowSeekChanged();
}

void Preferences::setShiftSeek(int v)
{
    v = std::clamp(v, 1, 60);
    if (m_shiftSeek == v) return;
    m_shiftSeek = v;
    save("controls/shiftSeek", v);
    emit shiftSeekChanged();
}

void Preferences::setSpeedStep(double v)
{
    v = std::clamp(v, 0.05, 1.0);
    if (std::abs(m_speedStep - v) < 1e-6) return;
    m_speedStep = v;
    save("controls/speedStep", v);
    emit speedStepChanged();
}

void Preferences::setVolumeStep(int v)
{
    v = std::clamp(v, 1, 20);
    if (m_volumeStep == v) return;
    m_volumeStep = v;
    save("controls/volumeStep", v);
    emit volumeStepChanged();
}

void Preferences::setClickToPause(bool v)
{
    if (m_clickToPause == v) return;
    m_clickToPause = v;
    save("controls/clickToPause", v);
    emit clickToPauseChanged();
}

void Preferences::setDoubleClickFullscreen(bool v)
{
    if (m_doubleClickFullscreen == v) return;
    m_doubleClickFullscreen = v;
    save("controls/doubleClickFullscreen", v);
    emit doubleClickFullscreenChanged();
}

void Preferences::setScrollAction(const QString &v)
{
    if (m_scrollAction == v) return;
    m_scrollAction = v;
    save("controls/scrollAction", v);
    emit scrollActionChanged();
}

// --- Advanced ---

void Preferences::setMpvLogLevel(const QString &v)
{
    if (m_mpvLogLevel == v) return;
    m_mpvLogLevel = v;
    save("advanced/mpvLogLevel", v);
    emit mpvLogLevelChanged();
}

void Preferences::setExtraMpvOptions(const QString &v)
{
    if (m_extraMpvOptions == v) return;
    m_extraMpvOptions = v;
    save("advanced/extraMpvOptions", v);
    emit extraMpvOptionsChanged();
}

// --- History ---

QVariantList Preferences::recentFiles() const
{
    QVariantList result;
    result.reserve(m_recentPaths.size());
    for (const QString &path : m_recentPaths) {
        const QUrl url(path);
        const bool isUrl = url.isValid() && !url.scheme().isEmpty() && !url.isLocalFile()
                           && path.contains(QStringLiteral("://"));
        QVariantMap item;
        item.insert(QStringLiteral("path"), path);
        item.insert(QStringLiteral("isUrl"), isUrl);
        if (isUrl) {
            const QString name = url.fileName();
            item.insert(QStringLiteral("title"), name.isEmpty() ? path : name);
            item.insert(QStringLiteral("folder"), url.host());
        } else {
            const QFileInfo info(path);
            item.insert(QStringLiteral("title"), info.fileName().isEmpty() ? path : info.fileName());
            item.insert(QStringLiteral("folder"), QDir::toNativeSeparators(info.dir().path()));
        }
        result.append(item);
    }
    return result;
}

void Preferences::addRecentFile(const QString &path)
{
    const QString cleaned = cleanFolderPath(path).trimmed();
    if (cleaned.isEmpty())
        return;
    m_recentPaths.removeAll(cleaned);
    m_recentPaths.prepend(cleaned);
    while (m_recentPaths.size() > 12)
        m_recentPaths.removeLast();
    save("history/recentFiles", m_recentPaths);
    emit recentFilesChanged();
}

void Preferences::removeRecentFile(const QString &path)
{
    if (m_recentPaths.removeAll(path) == 0)
        return;
    save("history/recentFiles", m_recentPaths);
    emit recentFilesChanged();
}

void Preferences::clearRecentFiles()
{
    if (m_recentPaths.isEmpty())
        return;
    m_recentPaths.clear();
    save("history/recentFiles", m_recentPaths);
    emit recentFilesChanged();
}

// --- Helpers & Reset ---

QString Preferences::watchLaterDir() const
{
    return m_watchLaterDir;
}

QString Preferences::defaultScreenshotFolder() const
{
    const QString pics = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    return QDir::toNativeSeparators(pics + QStringLiteral("/Lumina"));
}

void Preferences::resetAll()
{
    if (m_settings) {
        m_settings->clear();
        m_settings->sync();
    }

    setResumeBehavior(QStringLiteral("never"));
    setPauseOnOpen(false);
    setAutoLoadSiblings(true);
    setAfterPlayback(QStringLiteral("rewind"));
    setSingleInstance(true);
    setSingleInstanceAction(QStringLiteral("replace"));
    setDefaultPromptDismissed(false);
    setScreenshotFolder(QString());
    setScreenshotFormat(QStringLiteral("png"));
    setScreenshotIncludeSubtitles(true);

    setResizeOnOpen(QStringLiteral("fit"));
    setAnimateWindowResize(true);
    setLockAspect(true);
    setStayOnTop(false);
    setOscPosition(QStringLiteral("bottom"));
    setAutoMusicMode(true);
    setAutoHideSeconds(1.5);
    setShowRemaining(false);
    setBlurBackground(true);
    setReduceEffects(false);

    setHwdec(QStringLiteral("auto-safe"));
    setDeinterlace(QStringLiteral("auto"));
    setVideoSync(QStringLiteral("audio"));
    setInterpolation(false);
    setToneMapping(QStringLiteral("auto"));

    setMaxVolume(130);
    setRememberVolume(true);
    setLastVolume(100);
    setInitialVolume(100);
    setMuteOnStart(false);
    setAudioPitchCorrection(true);
    setPreferredAudioLanguage(QString());

    setAutoLoadSubtitles(QStringLiteral("fuzzy"));
    setPreferredSubtitleLanguage(QString());
    setSubtitleFont(QString());
    setSubtitleSize(42);
    setSubtitleColor(QStringLiteral("#FFFFFF"));
    setSubtitleBorder(QStringLiteral("#000000"));
    setSubtitlePosition(95);

    setCacheEnabled(true);
    setCacheSeconds(150);
    setDemuxerMaxMb(150);

    setArrowSeek(5);
    setShiftSeek(1);
    setSpeedStep(0.25);
    setVolumeStep(5);
    setClickToPause(true);
    setDoubleClickFullscreen(true);
    setScrollAction(QStringLiteral("volume"));

    setMpvLogLevel(QStringLiteral("warn"));
    setExtraMpvOptions(QString());
    clearRecentFiles();
}

void Preferences::applyExtraOptions(MpvController *mpv) const
{
    if (!mpv || m_extraMpvOptions.trimmed().isEmpty())
        return;
    const QStringList lines = m_extraMpvOptions.split('\n');
    for (QString line : lines) {
        line = line.trimmed();
        if (line.isEmpty() || line.startsWith('#'))
            continue;
        const int eq = line.indexOf('=');
        if (eq <= 0)
            continue;
        const QString key = line.left(eq).trimmed();
        const QString val = line.mid(eq + 1).trimmed();
        if (!key.isEmpty())
            mpv->setProperty(key, val);
    }
}

void Preferences::applyToMpv(MpvController *mpv, bool applyStartupAudio) const
{
    if (!mpv)
        return;

    // General
    mpv->setProperty(QStringLiteral("watch-later-directory"), m_watchLaterDir);
    const bool resume = (m_resumeBehavior == QStringLiteral("always"));
    mpv->setProperty(QStringLiteral("save-position-on-quit"), resume ? QStringLiteral("yes") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("resume-playback"), resume ? QStringLiteral("yes") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("autocreate-playlist"), m_autoLoadSiblings ? QStringLiteral("same") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("loop-playlist"), m_afterPlayback == QStringLiteral("loop") ? QStringLiteral("inf") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("keep-open"), m_afterPlayback == QStringLiteral("quit") ? QStringLiteral("no") : QStringLiteral("yes"));

    const QString shotDir = m_screenshotFolder.isEmpty() ? defaultScreenshotFolder() : m_screenshotFolder;
    QDir().mkpath(shotDir);
    mpv->setProperty(QStringLiteral("screenshot-directory"), shotDir);
    mpv->setProperty(QStringLiteral("screenshot-format"), m_screenshotFormat);

    // Video
    mpv->setProperty(QStringLiteral("hwdec"), m_hwdec);
    mpv->setProperty(QStringLiteral("deinterlace"), m_deinterlace);
    mpv->setProperty(QStringLiteral("video-sync"), m_interpolation ? QStringLiteral("display-resample") : m_videoSync);
    mpv->setProperty(QStringLiteral("interpolation"), m_interpolation ? QStringLiteral("yes") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("tone-mapping"), m_toneMapping);

    // Audio
    mpv->setProperty(QStringLiteral("volume-max"), QString::number(m_maxVolume));
    if (applyStartupAudio) {
        const int startVol = m_rememberVolume
            ? std::clamp(m_lastVolume, 0, m_maxVolume)
            : m_initialVolume;
        mpv->setProperty(QStringLiteral("volume"), QString::number(startVol));
        mpv->setProperty(QStringLiteral("mute"), m_muteOnStart ? QStringLiteral("yes") : QStringLiteral("no"));
    }
    mpv->setProperty(QStringLiteral("audio-pitch-correction"), m_audioPitchCorrection ? QStringLiteral("yes") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("alang"), m_preferredAudioLanguage);

    // Subtitles
    mpv->setProperty(QStringLiteral("sub-auto"), m_autoLoadSubtitles);
    mpv->setProperty(QStringLiteral("slang"), m_preferredSubtitleLanguage);
    if (!m_subtitleFont.isEmpty())
        mpv->setProperty(QStringLiteral("sub-font"), m_subtitleFont);
    mpv->setProperty(QStringLiteral("sub-font-size"), QString::number(m_subtitleSize));
    mpv->setProperty(QStringLiteral("sub-color"), m_subtitleColor);
    mpv->setProperty(QStringLiteral("sub-border-color"), m_subtitleBorder);
    mpv->setProperty(QStringLiteral("sub-pos"), QString::number(m_subtitlePosition));

    // Network
    mpv->setProperty(QStringLiteral("cache"), m_cacheEnabled ? QStringLiteral("yes") : QStringLiteral("no"));
    mpv->setProperty(QStringLiteral("cache-secs"), QString::number(m_cacheSeconds));
    mpv->setProperty(QStringLiteral("demuxer-max-bytes"), QStringLiteral("%1MiB").arg(m_demuxerMaxMb));

    // Advanced
    mpv->setLogLevel(m_mpvLogLevel);
    applyExtraOptions(mpv);
}

void Preferences::bindToMpv(MpvController *mpv, bool applyStartupAudio)
{
    if (!mpv)
        return;

    applyToMpv(mpv, applyStartupAudio);

    connect(this, &Preferences::resumeBehaviorChanged, mpv, [this, mpv] {
        const bool resume = (m_resumeBehavior == QStringLiteral("always"));
        mpv->setProperty(QStringLiteral("save-position-on-quit"), resume ? QStringLiteral("yes") : QStringLiteral("no"));
        mpv->setProperty(QStringLiteral("resume-playback"), resume ? QStringLiteral("yes") : QStringLiteral("no"));
    });
    connect(this, &Preferences::autoLoadSiblingsChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("autocreate-playlist"), m_autoLoadSiblings ? QStringLiteral("same") : QStringLiteral("no"));
    });
    connect(this, &Preferences::afterPlaybackChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("loop-playlist"), m_afterPlayback == QStringLiteral("loop") ? QStringLiteral("inf") : QStringLiteral("no"));
        mpv->setProperty(QStringLiteral("keep-open"), m_afterPlayback == QStringLiteral("quit") ? QStringLiteral("no") : QStringLiteral("yes"));
    });
    connect(this, &Preferences::screenshotFolderChanged, mpv, [this, mpv] {
        const QString dir = m_screenshotFolder.isEmpty() ? defaultScreenshotFolder() : m_screenshotFolder;
        QDir().mkpath(dir);
        mpv->setProperty(QStringLiteral("screenshot-directory"), dir);
    });
    connect(this, &Preferences::screenshotFormatChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("screenshot-format"), m_screenshotFormat);
    });

    connect(this, &Preferences::hwdecChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("hwdec"), m_hwdec);
    });
    connect(this, &Preferences::deinterlaceChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("deinterlace"), m_deinterlace);
    });
    connect(this, &Preferences::videoSyncChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("video-sync"), m_interpolation ? QStringLiteral("display-resample") : m_videoSync);
    });
    connect(this, &Preferences::interpolationChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("video-sync"), m_interpolation ? QStringLiteral("display-resample") : m_videoSync);
        mpv->setProperty(QStringLiteral("interpolation"), m_interpolation ? QStringLiteral("yes") : QStringLiteral("no"));
    });
    connect(this, &Preferences::toneMappingChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("tone-mapping"), m_toneMapping);
    });

    connect(this, &Preferences::maxVolumeChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("volume-max"), QString::number(m_maxVolume));
    });
    connect(this, &Preferences::audioPitchCorrectionChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("audio-pitch-correction"), m_audioPitchCorrection ? QStringLiteral("yes") : QStringLiteral("no"));
    });
    connect(this, &Preferences::preferredAudioLanguageChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("alang"), m_preferredAudioLanguage);
    });

    connect(this, &Preferences::autoLoadSubtitlesChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("sub-auto"), m_autoLoadSubtitles);
    });
    connect(this, &Preferences::preferredSubtitleLanguageChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("slang"), m_preferredSubtitleLanguage);
    });
    connect(this, &Preferences::subtitleFontChanged, mpv, [this, mpv] {
        if (!m_subtitleFont.isEmpty())
            mpv->setProperty(QStringLiteral("sub-font"), m_subtitleFont);
    });
    connect(this, &Preferences::subtitleSizeChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("sub-font-size"), QString::number(m_subtitleSize));
    });
    connect(this, &Preferences::subtitleColorChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("sub-color"), m_subtitleColor);
    });
    connect(this, &Preferences::subtitleBorderChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("sub-border-color"), m_subtitleBorder);
    });
    connect(this, &Preferences::subtitlePositionChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("sub-pos"), QString::number(m_subtitlePosition));
    });

    connect(this, &Preferences::cacheEnabledChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("cache"), m_cacheEnabled ? QStringLiteral("yes") : QStringLiteral("no"));
    });
    connect(this, &Preferences::cacheSecondsChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("cache-secs"), QString::number(m_cacheSeconds));
    });
    connect(this, &Preferences::demuxerMaxMbChanged, mpv, [this, mpv] {
        mpv->setProperty(QStringLiteral("demuxer-max-bytes"), QStringLiteral("%1MiB").arg(m_demuxerMaxMb));
    });

    connect(this, &Preferences::mpvLogLevelChanged, mpv, [this, mpv] {
        mpv->setLogLevel(m_mpvLogLevel);
    });
    connect(this, &Preferences::extraMpvOptionsChanged, mpv, [this, mpv] {
        applyExtraOptions(mpv);
    });
}
