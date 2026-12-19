#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>

class QSettings;
class MpvController;

/* Single source of truth for Lumina preferences.

   Persists to an INI file in AppConfigLocation (or an in-memory / temporary
   store for previews and tests). Every property listed here is wired to either
   libmpv, PlayerState, or the QML chrome — nothing decorative. */
class Preferences : public QObject
{
    Q_OBJECT

    // General
    Q_PROPERTY(QString resumeBehavior READ resumeBehavior WRITE setResumeBehavior NOTIFY resumeBehaviorChanged)
    Q_PROPERTY(bool pauseOnOpen READ pauseOnOpen WRITE setPauseOnOpen NOTIFY pauseOnOpenChanged)
    Q_PROPERTY(bool autoLoadSiblings READ autoLoadSiblings WRITE setAutoLoadSiblings NOTIFY autoLoadSiblingsChanged)
    Q_PROPERTY(QString afterPlayback READ afterPlayback WRITE setAfterPlayback NOTIFY afterPlaybackChanged)
    Q_PROPERTY(bool singleInstance READ singleInstance WRITE setSingleInstance NOTIFY singleInstanceChanged)
    Q_PROPERTY(QString singleInstanceAction READ singleInstanceAction WRITE setSingleInstanceAction NOTIFY singleInstanceActionChanged)
    Q_PROPERTY(bool defaultPromptDismissed READ defaultPromptDismissed WRITE setDefaultPromptDismissed NOTIFY defaultPromptDismissedChanged)
    Q_PROPERTY(QString screenshotFolder READ screenshotFolder WRITE setScreenshotFolder NOTIFY screenshotFolderChanged)
    Q_PROPERTY(QString screenshotFormat READ screenshotFormat WRITE setScreenshotFormat NOTIFY screenshotFormatChanged)
    Q_PROPERTY(bool screenshotIncludeSubtitles READ screenshotIncludeSubtitles WRITE setScreenshotIncludeSubtitles NOTIFY screenshotIncludeSubtitlesChanged)

    // Interface
    Q_PROPERTY(QString resizeOnOpen READ resizeOnOpen WRITE setResizeOnOpen NOTIFY resizeOnOpenChanged)
    Q_PROPERTY(bool animateWindowResize READ animateWindowResize WRITE setAnimateWindowResize NOTIFY animateWindowResizeChanged)
    Q_PROPERTY(bool lockAspect READ lockAspect WRITE setLockAspect NOTIFY lockAspectChanged)
    Q_PROPERTY(bool stayOnTop READ stayOnTop WRITE setStayOnTop NOTIFY stayOnTopChanged)
    Q_PROPERTY(QString oscPosition READ oscPosition WRITE setOscPosition NOTIFY oscPositionChanged)
    Q_PROPERTY(bool autoMusicMode READ autoMusicMode WRITE setAutoMusicMode NOTIFY autoMusicModeChanged)
    Q_PROPERTY(double autoHideSeconds READ autoHideSeconds WRITE setAutoHideSeconds NOTIFY autoHideSecondsChanged)
    Q_PROPERTY(bool showRemaining READ showRemaining WRITE setShowRemaining NOTIFY showRemainingChanged)
    Q_PROPERTY(bool blurBackground READ blurBackground WRITE setBlurBackground NOTIFY blurBackgroundChanged)
    Q_PROPERTY(bool reduceEffects READ reduceEffects WRITE setReduceEffects NOTIFY reduceEffectsChanged)

    // History
    Q_PROPERTY(QVariantList recentFiles READ recentFiles NOTIFY recentFilesChanged)

    // Video
    Q_PROPERTY(QString hwdec READ hwdec WRITE setHwdec NOTIFY hwdecChanged)
    Q_PROPERTY(QString deinterlace READ deinterlace WRITE setDeinterlace NOTIFY deinterlaceChanged)
    Q_PROPERTY(QString videoSync READ videoSync WRITE setVideoSync NOTIFY videoSyncChanged)
    Q_PROPERTY(bool interpolation READ interpolation WRITE setInterpolation NOTIFY interpolationChanged)
    Q_PROPERTY(QString toneMapping READ toneMapping WRITE setToneMapping NOTIFY toneMappingChanged)

    // Audio
    Q_PROPERTY(int maxVolume READ maxVolume WRITE setMaxVolume NOTIFY maxVolumeChanged)
    Q_PROPERTY(bool rememberVolume READ rememberVolume WRITE setRememberVolume NOTIFY rememberVolumeChanged)
    Q_PROPERTY(int lastVolume READ lastVolume WRITE setLastVolume NOTIFY lastVolumeChanged)
    Q_PROPERTY(int initialVolume READ initialVolume WRITE setInitialVolume NOTIFY initialVolumeChanged)
    Q_PROPERTY(bool muteOnStart READ muteOnStart WRITE setMuteOnStart NOTIFY muteOnStartChanged)
    Q_PROPERTY(bool audioPitchCorrection READ audioPitchCorrection WRITE setAudioPitchCorrection NOTIFY audioPitchCorrectionChanged)
    Q_PROPERTY(QString preferredAudioLanguage READ preferredAudioLanguage WRITE setPreferredAudioLanguage NOTIFY preferredAudioLanguageChanged)

    // Subtitles
    Q_PROPERTY(QString autoLoadSubtitles READ autoLoadSubtitles WRITE setAutoLoadSubtitles NOTIFY autoLoadSubtitlesChanged)
    Q_PROPERTY(QString preferredSubtitleLanguage READ preferredSubtitleLanguage WRITE setPreferredSubtitleLanguage NOTIFY preferredSubtitleLanguageChanged)
    Q_PROPERTY(QString subtitleFont READ subtitleFont WRITE setSubtitleFont NOTIFY subtitleFontChanged)
    Q_PROPERTY(int subtitleSize READ subtitleSize WRITE setSubtitleSize NOTIFY subtitleSizeChanged)
    Q_PROPERTY(QString subtitleColor READ subtitleColor WRITE setSubtitleColor NOTIFY subtitleColorChanged)
    Q_PROPERTY(QString subtitleBorder READ subtitleBorder WRITE setSubtitleBorder NOTIFY subtitleBorderChanged)
    Q_PROPERTY(int subtitlePosition READ subtitlePosition WRITE setSubtitlePosition NOTIFY subtitlePositionChanged)

    // Network
    Q_PROPERTY(bool cacheEnabled READ cacheEnabled WRITE setCacheEnabled NOTIFY cacheEnabledChanged)
    Q_PROPERTY(int cacheSeconds READ cacheSeconds WRITE setCacheSeconds NOTIFY cacheSecondsChanged)
    Q_PROPERTY(int demuxerMaxMb READ demuxerMaxMb WRITE setDemuxerMaxMb NOTIFY demuxerMaxMbChanged)

    // Controls
    Q_PROPERTY(int arrowSeek READ arrowSeek WRITE setArrowSeek NOTIFY arrowSeekChanged)
    Q_PROPERTY(int shiftSeek READ shiftSeek WRITE setShiftSeek NOTIFY shiftSeekChanged)
    Q_PROPERTY(double speedStep READ speedStep WRITE setSpeedStep NOTIFY speedStepChanged)
    Q_PROPERTY(int volumeStep READ volumeStep WRITE setVolumeStep NOTIFY volumeStepChanged)
    Q_PROPERTY(bool clickToPause READ clickToPause WRITE setClickToPause NOTIFY clickToPauseChanged)
    Q_PROPERTY(bool doubleClickFullscreen READ doubleClickFullscreen WRITE setDoubleClickFullscreen NOTIFY doubleClickFullscreenChanged)
    Q_PROPERTY(QString scrollAction READ scrollAction WRITE setScrollAction NOTIFY scrollActionChanged)

    // Advanced
    Q_PROPERTY(QString mpvLogLevel READ mpvLogLevel WRITE setMpvLogLevel NOTIFY mpvLogLevelChanged)
    Q_PROPERTY(QString extraMpvOptions READ extraMpvOptions WRITE setExtraMpvOptions NOTIFY extraMpvOptionsChanged)

public:
    /* When `storagePath` is empty, uses the default per-user INI file unless
       `ephemeral` is true (preview mode, never reads or writes disk). */
    explicit Preferences(QObject *parent = nullptr,
                         const QString &storagePath = QString(),
                         bool ephemeral = false);
    ~Preferences() override;

    // General
    QString resumeBehavior() const { return m_resumeBehavior; }
    void setResumeBehavior(const QString &v);
    bool pauseOnOpen() const { return m_pauseOnOpen; }
    void setPauseOnOpen(bool v);
    bool autoLoadSiblings() const { return m_autoLoadSiblings; }
    void setAutoLoadSiblings(bool v);
    QString afterPlayback() const { return m_afterPlayback; }
    void setAfterPlayback(const QString &v);
    bool singleInstance() const { return m_singleInstance; }
    void setSingleInstance(bool v);
    QString singleInstanceAction() const { return m_singleInstanceAction; }
    void setSingleInstanceAction(const QString &v);
    bool defaultPromptDismissed() const { return m_defaultPromptDismissed; }
    void setDefaultPromptDismissed(bool v);
    QString screenshotFolder() const { return m_screenshotFolder; }
    void setScreenshotFolder(const QString &v);
    QString screenshotFormat() const { return m_screenshotFormat; }
    void setScreenshotFormat(const QString &v);
    bool screenshotIncludeSubtitles() const { return m_screenshotIncludeSubtitles; }
    void setScreenshotIncludeSubtitles(bool v);

    // Interface
    QString resizeOnOpen() const { return m_resizeOnOpen; }
    void setResizeOnOpen(const QString &v);
    bool animateWindowResize() const { return m_animateWindowResize; }
    void setAnimateWindowResize(bool v);
    bool lockAspect() const { return m_lockAspect; }
    void setLockAspect(bool v);
    bool stayOnTop() const { return m_stayOnTop; }
    void setStayOnTop(bool v);
    QString oscPosition() const { return m_oscPosition; }
    void setOscPosition(const QString &v);
    bool autoMusicMode() const { return m_autoMusicMode; }
    void setAutoMusicMode(bool v);
    double autoHideSeconds() const { return m_autoHideSeconds; }
    void setAutoHideSeconds(double v);
    bool showRemaining() const { return m_showRemaining; }
    void setShowRemaining(bool v);
    bool blurBackground() const { return m_blurBackground; }
    void setBlurBackground(bool v);
    bool reduceEffects() const { return m_reduceEffects; }
    void setReduceEffects(bool v);

    // Video
    QString hwdec() const { return m_hwdec; }
    void setHwdec(const QString &v);
    QString deinterlace() const { return m_deinterlace; }
    void setDeinterlace(const QString &v);
    QString videoSync() const { return m_videoSync; }
    void setVideoSync(const QString &v);
    bool interpolation() const { return m_interpolation; }
    void setInterpolation(bool v);
    QString toneMapping() const { return m_toneMapping; }
    void setToneMapping(const QString &v);

    // Audio
    int maxVolume() const { return m_maxVolume; }
    void setMaxVolume(int v);
    bool rememberVolume() const { return m_rememberVolume; }
    void setRememberVolume(bool v);
    int lastVolume() const { return m_lastVolume; }
    void setLastVolume(int v);
    int initialVolume() const { return m_initialVolume; }
    void setInitialVolume(int v);
    bool muteOnStart() const { return m_muteOnStart; }
    void setMuteOnStart(bool v);
    bool audioPitchCorrection() const { return m_audioPitchCorrection; }
    void setAudioPitchCorrection(bool v);
    QString preferredAudioLanguage() const { return m_preferredAudioLanguage; }
    void setPreferredAudioLanguage(const QString &v);

    // Subtitles
    QString autoLoadSubtitles() const { return m_autoLoadSubtitles; }
    void setAutoLoadSubtitles(const QString &v);
    QString preferredSubtitleLanguage() const { return m_preferredSubtitleLanguage; }
    void setPreferredSubtitleLanguage(const QString &v);
    QString subtitleFont() const { return m_subtitleFont; }
    void setSubtitleFont(const QString &v);
    int subtitleSize() const { return m_subtitleSize; }
    void setSubtitleSize(int v);
    QString subtitleColor() const { return m_subtitleColor; }
    void setSubtitleColor(const QString &v);
    QString subtitleBorder() const { return m_subtitleBorder; }
    void setSubtitleBorder(const QString &v);
    int subtitlePosition() const { return m_subtitlePosition; }
    void setSubtitlePosition(int v);

    // Network
    bool cacheEnabled() const { return m_cacheEnabled; }
    void setCacheEnabled(bool v);
    int cacheSeconds() const { return m_cacheSeconds; }
    void setCacheSeconds(int v);
    int demuxerMaxMb() const { return m_demuxerMaxMb; }
    void setDemuxerMaxMb(int v);

    // Controls
    int arrowSeek() const { return m_arrowSeek; }
    void setArrowSeek(int v);
    int shiftSeek() const { return m_shiftSeek; }
    void setShiftSeek(int v);
    double speedStep() const { return m_speedStep; }
    void setSpeedStep(double v);
    int volumeStep() const { return m_volumeStep; }
    void setVolumeStep(int v);
    bool clickToPause() const { return m_clickToPause; }
    void setClickToPause(bool v);
    bool doubleClickFullscreen() const { return m_doubleClickFullscreen; }
    void setDoubleClickFullscreen(bool v);
    QString scrollAction() const { return m_scrollAction; }
    void setScrollAction(const QString &v);

    // Advanced
    QString mpvLogLevel() const { return m_mpvLogLevel; }
    void setMpvLogLevel(const QString &v);
    QString extraMpvOptions() const { return m_extraMpvOptions; }
    void setExtraMpvOptions(const QString &v);

    QVariantList recentFiles() const;
    Q_INVOKABLE void addRecentFile(const QString &path);
    Q_INVOKABLE void removeRecentFile(const QString &path);
    Q_INVOKABLE void clearRecentFiles();

    Q_INVOKABLE void resetAll();
    Q_INVOKABLE QString watchLaterDir() const;
    Q_INVOKABLE QString defaultScreenshotFolder() const;

    /* Apply all mpv-facing preferences to `mpv` and keep them in sync as the
       user changes settings. */
    void bindToMpv(MpvController *mpv, bool applyStartupAudio = true);
    void applyToMpv(MpvController *mpv, bool applyStartupAudio = false) const;

signals:
    void resumeBehaviorChanged();
    void pauseOnOpenChanged();
    void autoLoadSiblingsChanged();
    void afterPlaybackChanged();
    void singleInstanceChanged();
    void singleInstanceActionChanged();
    void defaultPromptDismissedChanged();
    void screenshotFolderChanged();
    void screenshotFormatChanged();
    void screenshotIncludeSubtitlesChanged();

    void resizeOnOpenChanged();
    void animateWindowResizeChanged();
    void lockAspectChanged();
    void stayOnTopChanged();
    void oscPositionChanged();
    void autoMusicModeChanged();
    void autoHideSecondsChanged();
    void showRemainingChanged();
    void blurBackgroundChanged();
    void reduceEffectsChanged();

    void hwdecChanged();
    void deinterlaceChanged();
    void videoSyncChanged();
    void interpolationChanged();
    void toneMappingChanged();

    void maxVolumeChanged();
    void rememberVolumeChanged();
    void lastVolumeChanged();
    void initialVolumeChanged();
    void muteOnStartChanged();
    void audioPitchCorrectionChanged();
    void preferredAudioLanguageChanged();

    void autoLoadSubtitlesChanged();
    void preferredSubtitleLanguageChanged();
    void subtitleFontChanged();
    void subtitleSizeChanged();
    void subtitleColorChanged();
    void subtitleBorderChanged();
    void subtitlePositionChanged();

    void cacheEnabledChanged();
    void cacheSecondsChanged();
    void demuxerMaxMbChanged();

    void arrowSeekChanged();
    void shiftSeekChanged();
    void speedStepChanged();
    void volumeStepChanged();
    void clickToPauseChanged();
    void doubleClickFullscreenChanged();
    void scrollActionChanged();

    void mpvLogLevelChanged();
    void extraMpvOptionsChanged();
    void recentFilesChanged();

private:
    void load();
    void save(const QString &key, const QVariant &value);
    void applyExtraOptions(MpvController *mpv) const;

    QSettings *m_settings = nullptr;
    QString m_watchLaterDir;

    // General
    QString m_resumeBehavior = QStringLiteral("never");
    bool m_pauseOnOpen = false;
    bool m_autoLoadSiblings = true;
    QString m_afterPlayback = QStringLiteral("rewind");
    bool m_singleInstance = true;
    QString m_singleInstanceAction = QStringLiteral("replace");
    bool m_defaultPromptDismissed = false;
    QString m_screenshotFolder;
    QString m_screenshotFormat = QStringLiteral("png");
    bool m_screenshotIncludeSubtitles = true;

    // Interface
    QString m_resizeOnOpen = QStringLiteral("fit");
    bool m_animateWindowResize = true;
    bool m_lockAspect = true;
    bool m_stayOnTop = false;
    QString m_oscPosition = QStringLiteral("bottom");
    bool m_autoMusicMode = true;
    double m_autoHideSeconds = 1.5;
    bool m_showRemaining = false;
    bool m_blurBackground = true;
    bool m_reduceEffects = false;

    // Video
    QString m_hwdec = QStringLiteral("auto-safe");
    QString m_deinterlace = QStringLiteral("auto");
    QString m_videoSync = QStringLiteral("audio");
    bool m_interpolation = false;
    QString m_toneMapping = QStringLiteral("auto");

    // Audio
    int m_maxVolume = 130;
    bool m_rememberVolume = true;
    int m_lastVolume = 100;
    int m_initialVolume = 100;
    bool m_muteOnStart = false;
    bool m_audioPitchCorrection = true;
    QString m_preferredAudioLanguage;

    // Subtitles
    QString m_autoLoadSubtitles = QStringLiteral("fuzzy");
    QString m_preferredSubtitleLanguage;
    QString m_subtitleFont;
    int m_subtitleSize = 42;
    QString m_subtitleColor = QStringLiteral("#FFFFFF");
    QString m_subtitleBorder = QStringLiteral("#000000");
    int m_subtitlePosition = 95;

    // Network
    bool m_cacheEnabled = true;
    int m_cacheSeconds = 150;
    int m_demuxerMaxMb = 150;

    // Controls
    int m_arrowSeek = 5;
    int m_shiftSeek = 1;
    double m_speedStep = 0.25;
    int m_volumeStep = 5;
    bool m_clickToPause = true;
    bool m_doubleClickFullscreen = true;
    QString m_scrollAction = QStringLiteral("volume");

    // Advanced
    QString m_mpvLogLevel = QStringLiteral("warn");
    QString m_extraMpvOptions;

    // History
    QStringList m_recentPaths;
};
