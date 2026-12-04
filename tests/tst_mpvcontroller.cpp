#include "core/MpvController.h"
#include "core/PlayerState.h"

#include <QFileInfo>
#include <QSignalSpy>
#include <QThread>
#include <QtTest>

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
};

QTEST_GUILESS_MAIN(MpvControllerTest)
#include "tst_mpvcontroller.moc"
