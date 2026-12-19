#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>

class MpvController;
class Preferences;

class PlayerState : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool paused READ paused NOTIFY pausedChanged)
    Q_PROPERTY(double position READ position NOTIFY positionChanged)
    Q_PROPERTY(double duration READ duration NOTIFY durationChanged)
    Q_PROPERTY(QString title READ title NOTIFY titleChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
    Q_PROPERTY(double volume READ volume NOTIFY volumeChanged)
    Q_PROPERTY(bool muted READ muted NOTIFY mutedChanged)
    Q_PROPERTY(double speed READ speed NOTIFY speedChanged)
    Q_PROPERTY(bool hasMedia READ hasMedia NOTIFY hasMediaChanged)
    Q_PROPERTY(bool buffering READ buffering NOTIFY bufferingChanged)
    Q_PROPERTY(QVariantList playlist READ playlist NOTIFY playlistChanged)
    Q_PROPERTY(QVariantList tracks READ tracks NOTIFY tracksChanged)
    Q_PROPERTY(int videoWidth READ videoWidth NOTIFY videoSizeChanged)
    Q_PROPERTY(int videoHeight READ videoHeight NOTIFY videoSizeChanged)
    Q_PROPERTY(double videoAspect READ videoAspect NOTIFY videoSizeChanged)
    Q_PROPERTY(bool audioOnly READ audioOnly NOTIFY audioOnlyChanged)
    Q_PROPERTY(QString artist READ artist NOTIFY artistChanged)
    Q_PROPERTY(QString album READ album NOTIFY albumChanged)
    Q_PROPERTY(QString artworkUrl READ artworkUrl NOTIFY artworkUrlChanged)
public:
    explicit PlayerState(MpvController &controller, QObject *parent = nullptr);
    // Preview-only state: no mpv core, values supplied by the harness.
    explicit PlayerState(QObject *parent = nullptr);
    void setPreferences(Preferences *prefs);
    void setPreviewPaused(bool value);
    void setPreviewPosition(double value);
    void setPreviewDuration(double value);
    void setPreviewTitle(const QString &value);
    void setPreviewVolume(double value);
    void setPreviewMuted(bool value);
    void setPreviewSpeed(double value);
    void setPreviewHasMedia(bool value);
    void setPreviewBuffering(bool value);
    void setPreviewPlaylist(const QVariantList &value);
    void setPreviewTracks(const QVariantList &value);
    void setPreviewVideoSize(int width, int height);
    bool paused() const { return m_paused; }
    double position() const { return m_position; }
    double duration() const { return m_duration; }
    QString title() const { return m_title; }
    QString error() const { return m_error; }
    double volume() const { return m_volume; }
    bool muted() const { return m_muted; }
    double speed() const { return m_speed; }
    bool hasMedia() const { return m_hasMedia; }
    bool buffering() const { return m_buffering; }
    QVariantList playlist() const { return m_playlist; }
    QVariantList tracks() const { return m_tracks; }
    int videoWidth() const { return m_videoWidth; }
    int videoHeight() const { return m_videoHeight; }
    double videoAspect() const;
    bool audioOnly() const { return m_audioOnly; }
    QString artist() const { return m_artist; }
    QString album() const { return m_album; }
    QString artworkUrl() const { return m_artworkUrl; }
    void setArtworkUrl(const QString &url);
    Q_INVOKABLE void togglePause();
    Q_INVOKABLE void openFile(const QString &path);
    Q_INVOKABLE void openFiles(const QStringList &paths);
    Q_INVOKABLE void enqueueFiles(const QStringList &paths);
    Q_INVOKABLE void seek(double seconds, bool exact = true);
    Q_INVOKABLE void seekRelative(double seconds);
    Q_INVOKABLE void setVolume(double volume);
    Q_INVOKABLE void toggleMute();
    Q_INVOKABLE void setSpeed(double speed);
    Q_INVOKABLE void playIndex(int index);
    Q_INVOKABLE void removeIndex(int index);
    Q_INVOKABLE void nextFile(bool previous = false);
    Q_INVOKABLE void selectTrack(const QString &type, int id);
    Q_INVOKABLE void addSubtitle(const QString &path);
    Q_INVOKABLE void frameStep(bool backwards = false);
    Q_INVOKABLE void screenshot();
    Q_INVOKABLE void clearWatchLater();
    Q_INVOKABLE void setProperty(const QString &name, const QString &value);
    Q_INVOKABLE static QString formatTime(double seconds);

signals:
    void pausedChanged();
    void positionChanged();
    void durationChanged();
    void titleChanged();
    void errorChanged();
    void volumeChanged();
    void mutedChanged();
    void speedChanged();
    void hasMediaChanged();
    void bufferingChanged();
    void playlistChanged();
    void tracksChanged();
    void videoSizeChanged();
    void audioOnlyChanged();
    void artistChanged();
    void albumChanged();
    void artworkUrlChanged();
    void toastRequested(const QString &text);
    void osdRequested(const QString &kind, const QString &text, double value, double maxValue);
    void quitAfterPlaybackRequested();

private:
    MpvController *m_controller = nullptr;
    Preferences *m_prefs = nullptr;
    bool m_paused = false;
    bool m_eofReached = false;
    double m_position = 0.0;
    double m_duration = 0.0;
    QString m_title;
    QString m_error;
    double m_volume = 100.0;
    bool m_muted = false;
    double m_speed = 1.0;
    bool m_hasMedia = false;
    bool m_buffering = false;
    QVariantList m_playlist;
    QVariantList m_tracks;
    int m_videoWidth = 0;
    int m_videoHeight = 0;
    bool m_audioOnly = false;
    bool m_haveTrackList = false;
    QString m_artist;
    QString m_album;
    QString m_artworkUrl;
    void updateTrackList(const QVariant &value);
    void updateMetadata(const QVariant &value);
    void resetFilePresentation();
};
