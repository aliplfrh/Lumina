#include "core/MpvController.h"
#include "core/PlayerState.h"

#include <QFileInfo>
#include <QSignalSpy>
#include <QThread>
#include <QtTest>
#include <limits>

class MpvControllerTest : public QObject
{
    Q_OBJECT
private slots:
    void initTestCase()
    {
        QVERIFY2(QFileInfo::exists(QStringLiteral(LUMINA_TEST_CLIP)),
                 "Run tests/generate-media.ps1 before testing.");
    }

    void callbacksDeliverStateOnQtThread()
    {
        MpvController player(true);
        PlayerState state(player);
        bool onGuiThread = false;
        connect(&state, &PlayerState::pausedChanged, this, [&] {
            onGuiThread = QThread::currentThread() == thread();
        });
        player.command({"set", "pause", "yes"});
        QTRY_VERIFY_WITH_TIMEOUT(state.paused(), 3000);
        QVERIFY(onGuiThread);
        player.command({"set", "pause", "no"});
        QTRY_VERIFY_WITH_TIMEOUT(!state.paused(), 3000);
    }

    void playbackAndExactSeek()
    {
        MpvController player(true);
        PlayerState state(player);
        QSignalSpy loaded(&player, &MpvController::fileLoaded);
        player.openFile(QStringLiteral(LUMINA_TEST_CLIP));
        QTRY_COMPARE_WITH_TIMEOUT(loaded.count(), 1, 5000);
        QTRY_VERIFY_WITH_TIMEOUT(state.duration() >= 4.9, 3000);
        QTRY_VERIFY_WITH_TIMEOUT(state.position() > 0.1, 3000);
        player.command({"set", "pause", "yes"});
        QTRY_VERIFY(state.paused());
        player.command({"seek", "2", "absolute+exact"});
        QTRY_VERIFY_WITH_TIMEOUT(qAbs(state.position() - 2.0) < 0.1, 3000);
    }

    void missingMediaReportsError()
    {
        MpvController player(true);
        QSignalSpy errors(&player, &MpvController::errorOccurred);
        player.openFile(QStringLiteral("Z:/lumina-nonexistent-test-file-8291.mp4"));
        QTRY_VERIFY_WITH_TIMEOUT(!errors.isEmpty(), 5000);
        QVERIFY(!errors.first().first().toString().isEmpty());
    }

    void invalidCommandReportsError()
    {
        MpvController player(true);
        QSignalSpy errors(&player, &MpvController::errorOccurred);
        player.command({"lumina-invalid-command"});
        QTRY_VERIFY_WITH_TIMEOUT(!errors.isEmpty(), 3000);
    }

    void asynchronousReplyErrorIsReported()
    {
        MpvController player(true);
        QSignalSpy errors(&player, &MpvController::errorOccurred);
        player.command({"set", "lumina-nonexistent-property", "yes"});
        QTRY_VERIFY_WITH_TIMEOUT(!errors.isEmpty(), 3000);
    }

    void repeatedShutdownWithPendingCallbacks()
    {
        for (int i = 0; i < 8; ++i) {
            MpvController player(true);
            player.openFile(QStringLiteral(LUMINA_TEST_CLIP));
            player.command({"set", "pause", "yes"});
        }
        QCoreApplication::processEvents();
    }

    void volumeMuteAndSpeedControls()
    {
        MpvController player(true);
        PlayerState state(player);
        state.setVolume(36);
        QTRY_COMPARE_WITH_TIMEOUT(state.volume(), 36.0, 3000);
        state.setVolume(400);
        QTRY_COMPARE(state.volume(), 100.0);
        state.setVolume(-10);
        QTRY_COMPARE(state.volume(), 0.0);
        state.toggleMute();
        QTRY_VERIFY(state.muted());
        state.toggleMute();
        QTRY_VERIFY(!state.muted());
        state.setSpeed(1.5);
        QTRY_COMPARE(state.speed(), 1.5);
        state.setSpeed(100);
        QTRY_COMPARE(state.speed(), 4.0);
    }

    void playlistAndTrackState()
    {
        MpvController player(true);
        PlayerState state(player);
        const QString clip = QStringLiteral(LUMINA_TEST_CLIP);
        state.openFiles({clip, clip});
        QTRY_COMPARE_WITH_TIMEOUT(state.playlist().size(), 2, 5000);
        QTRY_VERIFY(state.hasMedia());
        QTRY_VERIFY(!state.tracks().isEmpty());
        QVERIFY(!state.playlist().first().toMap().value("label").toString().isEmpty());
        state.playIndex(1);
        QTRY_VERIFY(state.playlist().at(1).toMap().value("current").toBool());
        state.removeIndex(0);
        QTRY_COMPARE(state.playlist().size(), 1);
    }

    void videoDisplaySizeFollowsTheFile()
    {
        MpvController player(true);
        PlayerState state(player);
        QCOMPARE(state.videoWidth(), 0);
        state.openFile(QStringLiteral(LUMINA_TEST_CLIP));
        QTRY_VERIFY_WITH_TIMEOUT(state.videoWidth() > 0, 5000);
        QCOMPARE(state.videoWidth(), 1280);
        QCOMPARE(state.videoHeight(), 720);
        QVERIFY(qAbs(state.videoAspect() - 16.0 / 9.0) < 0.01);
    }

    void audioOnlyIgnoresEmbeddedArtworkAndMetadataDoesNotLeak()
    {
        MpvController player(true);
        PlayerState state(player);
        QSignalSpy audioOnlyChanges(&state, &PlayerState::audioOnlyChanged);
        QSignalSpy artistChanges(&state, &PlayerState::artistChanged);
        QSignalSpy albumChanges(&state, &PlayerState::albumChanged);
        QSignalSpy artworkChanges(&state, &PlayerState::artworkUrlChanged);

        player.propertyChanged(QStringLiteral("track-list"), QVariantList{
            QVariantMap{{QStringLiteral("type"), QStringLiteral("audio")}, {QStringLiteral("id"), 1}},
            QVariantMap{{QStringLiteral("type"), QStringLiteral("video")}, {QStringLiteral("albumart"), true},
                        {QStringLiteral("id"), 2}}
        });
        QVERIFY(state.audioOnly());
        QCOMPARE(audioOnlyChanges.count(), 1);

        player.propertyChanged(QStringLiteral("metadata"), QVariantMap{
            {QStringLiteral("ARTIST"), QStringLiteral("Example Artist")},
            {QStringLiteral("ALBUM"), QStringLiteral("Example Album")},
            {QStringLiteral("cover-url"), QStringLiteral("https://example.test/cover.jpg")}
        });
        QCOMPARE(state.artist(), QStringLiteral("Example Artist"));
        QCOMPARE(state.album(), QStringLiteral("Example Album"));
        QVERIFY(state.artworkUrl().isEmpty()); // Never fetch an arbitrary metadata URL.
        player.albumArtReady("data:image/jpeg;base64,test");
        QCOMPARE(state.artworkUrl(), QStringLiteral("data:image/jpeg;base64,test"));

        // A real video track must override album-art classification.
        player.propertyChanged(QStringLiteral("track-list"), QVariantList{
            QVariantMap{{QStringLiteral("type"), QStringLiteral("audio")}, {QStringLiteral("id"), 1}},
            QVariantMap{{QStringLiteral("type"), QStringLiteral("video")}, {QStringLiteral("albumart"), false},
                        {QStringLiteral("id"), 2}}
        });
        QVERIFY(!state.audioOnly());
        QCOMPARE(audioOnlyChanges.count(), 2);

        // START_FILE clears presentation data immediately, even before the
        // incoming file's metadata and tracks have arrived.
        player.fileStarted();
        QVERIFY(!state.audioOnly());
        QVERIFY(state.artist().isEmpty());
        QVERIFY(state.album().isEmpty());
        QVERIFY(state.artworkUrl().isEmpty());
        QCOMPARE(artistChanges.count(), 2);
        QCOMPARE(albumChanges.count(), 2);
        QCOMPARE(artworkChanges.count(), 2);
        player.propertyChanged(QStringLiteral("metadata"), QVariantMap{});
        QVERIFY(state.artworkUrl().isEmpty());
    }

    void formattedTimeHandlesHoursAndInvalidValues()
    {
        QCOMPARE(PlayerState::formatTime(0), QString("00:00"));
        QCOMPARE(PlayerState::formatTime(8), QString("00:08"));
        QCOMPARE(PlayerState::formatTime(75.9), QString("01:15"));
        QCOMPARE(PlayerState::formatTime(3661), QString("1:01:01"));
        QCOMPARE(PlayerState::formatTime(-10), QString("00:00"));
        QCOMPARE(PlayerState::formatTime(std::numeric_limits<double>::infinity()), QString("00:00"));
    }

    void rewindsToStartOnEndOfFile()
    {
        MpvController player(true);
        PlayerState state(player);
        QSignalSpy loaded(&player, &MpvController::fileLoaded);
        state.openFile(QStringLiteral(LUMINA_TEST_CLIP));
        QTRY_COMPARE_WITH_TIMEOUT(loaded.count(), 1, 5000);
        QTRY_VERIFY_WITH_TIMEOUT(state.duration() >= 4.9, 3000);

        // Jump right before the end so playback reaches EOF quickly.
        state.seek(state.duration() - 0.15, true);
        QTRY_VERIFY_WITH_TIMEOUT(state.paused() && state.position() < 0.25, 5000);
    }

    void emitsStructuredOsdOnVolumeChange()
    {
        MpvController player(true);
        PlayerState state(player);
        QSignalSpy osd(&state, &PlayerState::osdRequested);
        state.setVolume(49);
        QCOMPARE(osd.count(), 1);
        QCOMPARE(osd.first().at(0).toString(), QStringLiteral("volume"));
        QCOMPARE(osd.first().at(1).toString(), QStringLiteral("49%"));
        QCOMPARE(osd.first().at(2).toDouble(), 49.0);
    }
};

QTEST_GUILESS_MAIN(MpvControllerTest)
#include "tst_mpvcontroller.moc"
