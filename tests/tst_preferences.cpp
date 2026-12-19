#include "core/MpvController.h"
#include "core/PlayerState.h"
#include "core/Preferences.h"

#include <QDir>
#include <QTemporaryDir>
#include <QtTest>

class PreferencesTest : public QObject
{
    Q_OBJECT

private slots:
    void musicAndDockedController()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        const auto ini = dir.filePath("interface.ini");
        {
            Preferences prefs(nullptr, ini);
            QVERIFY(prefs.autoMusicMode());
            QCOMPARE(prefs.oscPosition(), "bottom");
            prefs.setAutoMusicMode(false);
            prefs.setOscPosition("docked");
            prefs.setOscPosition("invalid");
        }
        Preferences restored(nullptr, ini);
        QVERIFY(!restored.autoMusicMode());
        QCOMPARE(restored.oscPosition(), "docked");
        restored.resetAll();
        QVERIFY(restored.autoMusicMode());
        QCOMPARE(restored.oscPosition(), "bottom");
    }

    void persistsAndReloads()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        const QString ini = dir.filePath(QStringLiteral("prefs.ini"));

        {
            Preferences p(nullptr, ini, false);
            QCOMPARE(p.resumeBehavior(), QStringLiteral("never"));
            QCOMPARE(p.afterPlayback(), QStringLiteral("rewind"));
            QCOMPARE(p.autoHideSeconds(), 1.5);
            QCOMPARE(p.singleInstance(), true);
            QCOMPARE(p.singleInstanceAction(), QStringLiteral("replace"));
            QCOMPARE(p.defaultPromptDismissed(), false);

            p.setResumeBehavior(QStringLiteral("always"));
            p.setSingleInstance(false);
            p.setSingleInstanceAction(QStringLiteral("append"));
            p.setDefaultPromptDismissed(true);
            p.setPauseOnOpen(true);
            p.setAutoLoadSiblings(false);
            p.setAfterPlayback(QStringLiteral("loop"));
            p.setScreenshotFormat(QStringLiteral("webp"));
            p.setScreenshotIncludeSubtitles(false);
            p.setOscPosition(QStringLiteral("top"));
            p.setAutoHideSeconds(0.5);
            p.setShowRemaining(true);
            p.setHwdec(QStringLiteral("d3d11va"));
            p.setMaxVolume(150);
            p.setSubtitleSize(54);
            p.setSubtitlePosition(85);
            p.setCacheEnabled(false);
            p.setArrowSeek(10);
            p.setShiftSeek(2);
            p.setSpeedStep(0.1);
            p.setVolumeStep(10);
            p.setScrollAction(QStringLiteral("seek"));
            p.setMpvLogLevel(QStringLiteral("info"));
            p.setExtraMpvOptions(QStringLiteral("dither-depth=auto"));
            p.addRecentFile(QStringLiteral("C:/Videos/alpha.mp4"));
            p.addRecentFile(QStringLiteral("C:/Videos/beta.mkv"));
            p.addRecentFile(QStringLiteral("C:/Videos/alpha.mp4"));
        }

        Preferences reloaded(nullptr, ini, false);
        QCOMPARE(reloaded.resumeBehavior(), QStringLiteral("always"));
        QCOMPARE(reloaded.singleInstance(), false);
        QCOMPARE(reloaded.singleInstanceAction(), QStringLiteral("append"));
        QCOMPARE(reloaded.defaultPromptDismissed(), true);
        QCOMPARE(reloaded.pauseOnOpen(), true);
        QCOMPARE(reloaded.autoLoadSiblings(), false);
        QCOMPARE(reloaded.afterPlayback(), QStringLiteral("loop"));
        QCOMPARE(reloaded.screenshotFormat(), QStringLiteral("webp"));
        QCOMPARE(reloaded.screenshotIncludeSubtitles(), false);
        QCOMPARE(reloaded.oscPosition(), QStringLiteral("top"));
        QCOMPARE(reloaded.autoHideSeconds(), 0.5);
        QCOMPARE(reloaded.showRemaining(), true);
        QCOMPARE(reloaded.hwdec(), QStringLiteral("d3d11va"));
        QCOMPARE(reloaded.maxVolume(), 150);
        QCOMPARE(reloaded.subtitleSize(), 54);
        QCOMPARE(reloaded.subtitlePosition(), 85);
        QCOMPARE(reloaded.cacheEnabled(), false);
        QCOMPARE(reloaded.arrowSeek(), 10);
        QCOMPARE(reloaded.shiftSeek(), 2);
        QCOMPARE(reloaded.speedStep(), 0.1);
        QCOMPARE(reloaded.volumeStep(), 10);
        QCOMPARE(reloaded.scrollAction(), QStringLiteral("seek"));
        QCOMPARE(reloaded.mpvLogLevel(), QStringLiteral("info"));
        QCOMPARE(reloaded.extraMpvOptions(), QStringLiteral("dither-depth=auto"));
        QCOMPARE(reloaded.recentFiles().size(), 2);
        QCOMPARE(reloaded.recentFiles().first().toMap().value("title").toString(), QStringLiteral("alpha.mp4"));

        reloaded.removeRecentFile(QStringLiteral("C:/Videos/alpha.mp4"));
        QCOMPARE(reloaded.recentFiles().size(), 1);
        QCOMPARE(reloaded.recentFiles().first().toMap().value("title").toString(), QStringLiteral("beta.mkv"));

        reloaded.resetAll();
        QCOMPARE(reloaded.resumeBehavior(), QStringLiteral("never"));
        QCOMPARE(reloaded.afterPlayback(), QStringLiteral("rewind"));
        QCOMPARE(reloaded.autoHideSeconds(), 1.5);
        QCOMPARE(reloaded.singleInstance(), true);
        QCOMPARE(reloaded.singleInstanceAction(), QStringLiteral("replace"));
        QCOMPARE(reloaded.defaultPromptDismissed(), false);
        QCOMPARE(reloaded.recentFiles().size(), 0);
        QCOMPARE(reloaded.hwdec(), QStringLiteral("auto-safe"));
        QCOMPARE(reloaded.maxVolume(), 130);
        QCOMPARE(reloaded.subtitleSize(), 42);
        QCOMPARE(reloaded.arrowSeek(), 5);
    }

    void clampsBounds()
    {
        Preferences p(nullptr, QString(), true);
        p.setAutoHideSeconds(99);
        QCOMPARE(p.autoHideSeconds(), 10.0);
        p.setAutoHideSeconds(0);
        QCOMPARE(p.autoHideSeconds(), 0.5);
        p.setMaxVolume(500);
        QCOMPARE(p.maxVolume(), 200);
        p.setMaxVolume(50);
        QCOMPARE(p.maxVolume(), 100);
        p.setSubtitleSize(200);
        QCOMPARE(p.subtitleSize(), 96);
    }

    void wiresLiveToMpv()
    {
        MpvController mpv(true);
        Preferences p(nullptr, QString(), true);
        p.bindToMpv(&mpv, false);

        auto asText = [&mpv](const QString &name) {
            const QVariant v = mpv.property(name);
            if (v.metaType().id() == QMetaType::QVariantList)
                return v.toStringList().join(',');
            return v.toString();
        };

        QCOMPARE(asText(QStringLiteral("hwdec")), QStringLiteral("auto-safe"));
        QCOMPARE(mpv.property(QStringLiteral("resume-playback")).toBool(), false);
        QCOMPARE(mpv.property(QStringLiteral("save-position-on-quit")).toBool(), false);
        QCOMPARE(mpv.property(QStringLiteral("sub-font-size")).toInt(), 42);
        QCOMPARE(mpv.property(QStringLiteral("sub-pos")).toInt(), 95);
        QCOMPARE(mpv.property(QStringLiteral("volume-max")).toInt(), 130);
        QCOMPARE(asText(QStringLiteral("screenshot-format")), QStringLiteral("png"));

        p.setHwdec(QStringLiteral("no"));
        QCOMPARE(asText(QStringLiteral("hwdec")), QStringLiteral("no"));

        p.setSubtitleSize(60);
        QCOMPARE(mpv.property(QStringLiteral("sub-font-size")).toInt(), 60);

        p.setSubtitlePosition(80);
        QCOMPARE(mpv.property(QStringLiteral("sub-pos")).toInt(), 80);

        p.setMaxVolume(160);
        QCOMPARE(mpv.property(QStringLiteral("volume-max")).toInt(), 160);

        p.setAfterPlayback(QStringLiteral("loop"));
        QCOMPARE(asText(QStringLiteral("loop-playlist")), QStringLiteral("inf"));

        p.setScreenshotFormat(QStringLiteral("webp"));
        QCOMPARE(asText(QStringLiteral("screenshot-format")), QStringLiteral("webp"));

        p.setDeinterlace(QStringLiteral("yes"));
        QCOMPARE(mpv.property(QStringLiteral("deinterlace")).toBool(), true);

        p.setToneMapping(QStringLiteral("hable"));
        QCOMPARE(asText(QStringLiteral("tone-mapping")), QStringLiteral("hable"));

        p.setCacheEnabled(false);
        QCOMPARE(mpv.property(QStringLiteral("cache")).toBool(), false);

        p.setExtraMpvOptions(QStringLiteral("# comment\ncontrast=5\n"));
        QCOMPARE(mpv.property(QStringLiteral("contrast")).toInt(), 5);
    }

    void remembersLastVolumeAcrossRestarts()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        const QString ini = dir.filePath(QStringLiteral("vol.ini"));

        {
            MpvController mpv(true);
            Preferences prefs(nullptr, ini, false);
            prefs.bindToMpv(&mpv, true);
            PlayerState state(mpv);
            state.setPreferences(&prefs);

            state.setVolume(50);
            QCOMPARE(prefs.lastVolume(), 50);
        }

        // Fresh restart: mpv must initialize to the remembered volume (50).
        MpvController mpv2(true);
        Preferences reloaded(nullptr, ini, false);
        QCOMPARE(reloaded.lastVolume(), 50);
        reloaded.bindToMpv(&mpv2, true);
        QCOMPARE(qRound(mpv2.property(QStringLiteral("volume")).toDouble()), 50);
    }
};

QTEST_GUILESS_MAIN(PreferencesTest)
#include "tst_preferences.moc"
