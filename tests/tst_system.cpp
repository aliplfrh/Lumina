#include "app/AppInfo.h"
#include "app/FileAssociations.h"
#include "app/SingleInstance.h"
#include "core/UpdateChecker.h"

#include <QSignalSpy>
#include <QUuid>
#include <QtTest>
#ifdef Q_OS_WIN
#include <windows.h>
#endif

class SystemFeaturesTest : public QObject
{
    Q_OBJECT

private slots:
#ifdef Q_OS_WIN
    void registrationRespectsOtherHandlers()
    {
        // Redirect this process's HKCU before exercising registration and removal.
        struct Sandbox {
            std::wstring path = (QStringLiteral("Software\\LuminaTest_")
                + QUuid::createUuid().toString(QUuid::Id128)).toStdWString();
            HKEY key = nullptr;
            ~Sandbox() {
                RegOverridePredefKey(HKEY_CURRENT_USER, nullptr);
                if (key) {
                    RegCloseKey(key);
                    RegDeleteTreeW(HKEY_CURRENT_USER, path.c_str());
                }
            }
        } sandbox;
        QVERIFY(RegCreateKeyExW(HKEY_CURRENT_USER, sandbox.path.c_str(), 0, nullptr, 0,
                                KEY_ALL_ACCESS, nullptr, &sandbox.key, nullptr) == ERROR_SUCCESS);
        QVERIFY(RegOverridePredefKey(HKEY_CURRENT_USER, sandbox.key) == ERROR_SUCCESS);
        QSettings mp4("HKEY_CURRENT_USER\\Software\\Classes\\.mp4", QSettings::NativeFormat);
        mp4.setValue(".", "Other.Player");
        mp4.setValue("OpenWithProgids/Other.Player", "keep");
        QSettings choice("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\FileExts\\.mp4\\UserChoice",
                         QSettings::NativeFormat);
        choice.setValue("ProgId", "Other.Player");
        QVERIFY(!FileAssociations::registered());
        QString error;
        QVERIFY2(FileAssociations::registerDefaults(&error, {"video"}), qPrintable(error));
        QCOMPARE(FileAssociations::registeredTypes(), FileAssociations::extensionsForCategories({"video"}));
        QCOMPARE(mp4.value(".").toString(), "Other.Player");
        QCOMPARE(choice.value("ProgId").toString(), "Other.Player");
        mp4.setValue(".", "Lumina.Media");
        QVERIFY(FileAssociations::unregisterDefaults());
        QVERIFY(!mp4.contains("."));
        QCOMPARE(mp4.value("OpenWithProgids/Other.Player").toString(), "keep");
        QCOMPARE(choice.value("ProgId").toString(), "Other.Player");
    }
#endif
    void onlyKnownHandlersCountAsLumina()
    {
        QVERIFY(!FileAssociations::isLuminaProgId("Lumina.Unrelated"));
        QVERIFY(!FileAssociations::isLuminaProgId(""));
        QVERIFY(FileAssociations::isLuminaProgId("lumina.video.mp4"));
        QVERIFY(FileAssociations::isLuminaProgId("Applications\\Lumina.exe"));
        for (const auto &ext : FileAssociations::extensions())
            QVERIFY(FileAssociations::isLuminaProgId(FileAssociations::progIdForExtension(ext)));
    }

    void comparesSemanticVersions()
    {
        QCOMPARE(UpdateChecker::compareVersions("0.1.2", "0.1.2"), 0);
        QCOMPARE(UpdateChecker::compareVersions("v0.1.2", "0.1.2"), 0);
        QCOMPARE(UpdateChecker::compareVersions("0.1.2", "0.1.3"), -1);
        QCOMPARE(UpdateChecker::compareVersions("0.2.0", "0.1.9"), 1);
        QCOMPARE(UpdateChecker::compareVersions("1.0.0", "0.99.99"), 1);
        QCOMPARE(UpdateChecker::compareVersions("0.2.0-beta.1", "0.2.0"), -1);
        QCOMPARE(UpdateChecker::compareVersions("0.2.0", "0.2.0-rc.1"), 1);
        QCOMPARE(UpdateChecker::compareVersions("0.2.0-alpha", "0.2.0-beta"), -1);
    }

    void parsesGitHubReleasesAndSkipsDrafts()
    {
        const QByteArray payload = QByteArrayLiteral(
            "["
            "  {"
            "    \"tag_name\": \"v9.9.9\","
            "    \"draft\": true,"
            "    \"prerelease\": false,"
            "    \"html_url\": \"https://github.com/aliplfrh/Lumina/releases/tag/v9.9.9\","
            "    \"body\": \"Draft release\""
            "  },"
            "  {"
            "    \"tag_name\": \"v0.1.1\","
            "    \"draft\": false,"
            "    \"prerelease\": true,"
            "    \"html_url\": \"https://github.com/aliplfrh/Lumina/releases/tag/v0.1.1\","
            "    \"body\": \"Older release\""
            "  },"
            "  {"
            "    \"tag_name\": \"v0.1.3\","
            "    \"draft\": false,"
            "    \"prerelease\": true,"
            "    \"html_url\": \"https://github.com/aliplfrh/Lumina/releases/tag/v0.1.3\","
            "    \"body\": \"Latest pre-release\""
            "  }"
            "]");

        const auto info = UpdateChecker::parseLatestRelease(payload);
        QVERIFY(info.valid);
        QCOMPARE(info.version, QStringLiteral("0.1.3"));
        QCOMPARE(info.htmlUrl, QStringLiteral("https://github.com/aliplfrh/Lumina/releases/tag/v0.1.3"));
        QCOMPARE(info.notes, QStringLiteral("Latest pre-release"));
        QCOMPARE(info.prerelease, true);
    }

    void stripsHkcuPrefixAndFiltersCategories()
    {
        QCOMPARE(FileAssociations::stripHkcuPrefix(
                     QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\Test")),
                 QStringLiteral("Software\\Microsoft\\Windows\\Test"));
        QCOMPARE(FileAssociations::stripHkcuPrefix(
                     QStringLiteral("Software\\Already\\Relative")),
                 QStringLiteral("Software\\Already\\Relative"));

        const QStringList all = FileAssociations::extensions();
        const QStringList video = FileAssociations::extensionsForCategories({QStringLiteral("video")});
        const QStringList audio = FileAssociations::extensionsForCategories({QStringLiteral("audio")});
        const QStringList playlist = FileAssociations::extensionsForCategories({QStringLiteral("playlist")});

        QVERIFY(all.size() >= 55);
        QVERIFY(video.contains(QStringLiteral(".mp4")));
        QVERIFY(video.contains(QStringLiteral(".mkv")));
        QVERIFY(!video.contains(QStringLiteral(".mp3")));

        QVERIFY(audio.contains(QStringLiteral(".mp3")));
        QVERIFY(audio.contains(QStringLiteral(".flac")));
        QVERIFY(!audio.contains(QStringLiteral(".mp4")));

        QVERIFY(playlist.contains(QStringLiteral(".m3u8")));
        QVERIFY(!playlist.contains(QStringLiteral(".mp4")));

        const QStringList videoAndPlaylist = FileAssociations::extensionsForCategories(
            {QStringLiteral("video"), QStringLiteral("playlist")});
        QCOMPARE(videoAndPlaylist.size(), video.size() + playlist.size());

        QCOMPARE(FileAssociations::progIdForExtension(QStringLiteral(".mp4")), QStringLiteral("Lumina.Video.MP4"));
        QCOMPARE(FileAssociations::iconResourceIdForExtension(QStringLiteral(".mp4")), 101);
        QCOMPARE(FileAssociations::progIdForExtension(QStringLiteral(".flac")), QStringLiteral("Lumina.Audio.FLAC"));
        QCOMPARE(FileAssociations::iconResourceIdForExtension(QStringLiteral(".flac")), 116);
        QCOMPARE(FileAssociations::progIdForExtension(QStringLiteral(".m3u8")), QStringLiteral("Lumina.Playlist"));
        QCOMPARE(FileAssociations::iconResourceIdForExtension(QStringLiteral(".m3u8")), 120);

        QVERIFY(FileAssociations::isLuminaProgId(QStringLiteral("Lumina.Media")));
        QVERIFY(FileAssociations::isLuminaProgId(QStringLiteral("Lumina.Video.MKV")));
        QVERIFY(!FileAssociations::isLuminaProgId(QStringLiteral("VLC.mp4")));

        QCOMPARE(FileAssociations::settingsUrl().toString(),
                 QStringLiteral("ms-settings:defaultapps?registeredAppUser=Lumina"));
    }

    void handsOffFilesBetweenInstances()
    {
        const QString serverName = QStringLiteral("Lumina_Test_")
            + QUuid::createUuid().toString(QUuid::Id128);

        SingleInstance primary(serverName);
        QVERIFY(primary.startServer());

        QSignalSpy spy(&primary, &SingleInstance::activationRequested);
        const QStringList sent = {QStringLiteral("C:/Videos/movie.mkv"), QStringLiteral("C:/Videos/next.mp4")};

        bool sentOk = false;
        QThread *senderThread = QThread::create([&] {
            SingleInstance secondary(serverName);
            sentOk = secondary.sendToPrimary(sent);
        });
        senderThread->start();

        QTRY_COMPARE_WITH_TIMEOUT(spy.count(), 1, 2000);
        QVERIFY(senderThread->wait(2000));
        delete senderThread;
        QVERIFY(sentOk);

        const QStringList received = spy.takeFirst().at(0).toStringList();
        QCOMPARE(received, sent);
    }
};

QTEST_MAIN(SystemFeaturesTest)
#include "tst_system.moc"
