#include "core/MpvController.h"
#include "core/MpvRenderItem.h"
#include "core/PlayerState.h"
#include "core/Preferences.h"
#include "core/UpdateChecker.h"
#include "AppInfo.h"
#include "Associations.h"
#include "FileAssociations.h"
#include "SingleInstance.h"
#include "WindowChrome.h"

#include <QCommandLineParser>
#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
#include <QIcon>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSaveFile>
#include <QScreen>
#include <QSurfaceFormat>
#include <QTextStream>
#include <QThread>
#include <QTimer>
#include <algorithm>
#include <cstdio>

int main(int argc, char **argv)
{
    // Qt 6 calls this OpenGL, not the obsolete OpenGLRhi enum in the PRD.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QSurfaceFormat format;
    format.setVersion(3, 3);
    format.setProfile(QSurfaceFormat::CoreProfile);
    format.setSwapInterval(1);
    QSurfaceFormat::setDefaultFormat(format);
    QQuickStyle::setStyle("Basic");
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("Lumina");
    QCoreApplication::setApplicationName("Lumina");
    QCoreApplication::setApplicationVersion("0.1.4");
    QGuiApplication::setApplicationDisplayName(AppInfo::displayName());
    QGuiApplication::setWindowIcon(QIcon(":/branding/lumina.png"));
    QCommandLineParser parser;
    parser.setApplicationDescription("Lumina — a minimal desktop media player");
    parser.addHelpOption();
    parser.addVersionOption();
    parser.addOption({"smoke-test", "Run the 10-second visible M0 acceptance probe."});
    parser.addOption({"docked", "Use the docked controller for a geometry report."});
    parser.addOption({"report", "Write probe results as JSON.", "path", "m0-report.json"});
    parser.addOption({"screenshot", "Save the composited QML/video frame.", "path", "m0-blur.png"});
    parser.addOption({"geometry-report",
        "Open the file, size the window to it, write the geometry as JSON and quit.",
        "path"});
    parser.addOption({"register-defaults",
        "Register Lumina as a media player for this user and exit."});
    parser.addOption({"unregister-defaults",
        "Remove Lumina's per-user registration and exit."});
    parser.addOption({"set-defaults",
        "Register Lumina, then open the Windows page that confirms defaults."});
    parser.addOption({"categories",
        "Comma-separated format categories to register: video,audio,playlist.",
        "list"});
    parser.addOption({"register-context-menu",
        "Add 'Play with Lumina' to the File Explorer context menu and exit."});
    parser.addOption({"unregister-context-menu",
        "Remove 'Play with Lumina' from the File Explorer context menu and exit."});
    parser.addOption({"list-types",
        "Print the file types Lumina registers, one per line, and exit."});
    parser.addPositionalArgument("file", "Local video to play.", "[file...]");
    parser.process(app);
    const bool smoke = parser.isSet("smoke-test");
    const bool geometryReport = parser.isSet("geometry-report");

    // Registration is a maintenance action: it must not need a window, a
    // renderer or mpv, so it runs before any of those are created.
    if (parser.isSet("list-types")) {
        QStringList cats;
        if (parser.isSet("categories"))
            cats = parser.value("categories").split(',', Qt::SkipEmptyParts);
        const auto types = FileAssociations::extensionsForCategories(cats);
        for (const auto &ext : types)
            std::printf("%s\n", qUtf8Printable(ext));
        return types.isEmpty() ? 2 : 0;
    }
    if (parser.isSet("register-defaults") || parser.isSet("unregister-defaults")
        || parser.isSet("set-defaults") || parser.isSet("register-context-menu")
        || parser.isSet("unregister-context-menu")) {
        QTextStream out(stdout);
        QTextStream err(stderr);
        bool ok = true;
        QStringList cats;
        if (parser.isSet("categories"))
            cats = parser.value("categories").split(',', Qt::SkipEmptyParts);

        if (parser.isSet("unregister-defaults")) {
            ok = Associations::unregisterForCurrentUser(out);
        } else {
            if (parser.isSet("register-defaults") || parser.isSet("set-defaults")) {
                ok = Associations::registerForCurrentUser(out, err, cats);
                if (ok && parser.isSet("set-defaults"))
                    ok = FileAssociations::openDefaultAppsSettings();
            }
            if (ok && parser.isSet("register-context-menu"))
                ok = Associations::registerContextMenu(out, err);
            if (ok && parser.isSet("unregister-context-menu"))
                ok = Associations::unregisterContextMenu(out);
        }
        out.flush();
        err.flush();
        return ok ? 0 : 1;
    }
    if (smoke && parser.positionalArguments().isEmpty()) {
        std::fprintf(stderr, "--smoke-test requires a generated 60 fps file.\n");
        return 2;
    }

    // Load bundled Inter font (SF Pro-like) before initializing QML surfaces.
    AppInfo::initUiFont();

    try {
        // Destruction order: QML window/renderer, state, controller/core.
        Preferences prefs(nullptr, QString(), smoke || geometryReport);
        if (geometryReport) {
            prefs.setAutoLoadSiblings(false);
            if (parser.isSet("docked"))
                prefs.setOscPosition("docked");
        }
        SingleInstance singleInstance;
        const bool useSingleInstance = !smoke && !geometryReport;
        if (useSingleInstance && prefs.singleInstance()) {
            if (singleInstance.sendToPrimary(parser.positionalArguments()))
                return 0;
            singleInstance.startServer();
        }
        if (useSingleInstance) {
            QObject::connect(&prefs, &Preferences::singleInstanceChanged, &app, [&] {
                if (prefs.singleInstance())
                    singleInstance.startServer();
                else
                    singleInstance.stopServer();
            });
        }

        MpvController controller;
        prefs.bindToMpv(&controller, !(smoke || geometryReport));
        PlayerState state(controller);
        state.setPreferences(&prefs);
        WindowChrome chrome;
        AppInfo appInfo;
        FileAssociations fileTypes;
        UpdateChecker updater(QCoreApplication::applicationVersion());
        QQmlApplicationEngine engine;
        qmlRegisterType<MpvRenderItem>("Lumina", 1, 0, "MpvRenderItem");
        engine.rootContext()->setContextProperty("Player", &state);
        engine.rootContext()->setContextProperty("Prefs", &prefs);
        engine.rootContext()->setContextProperty("Chrome", &chrome);
        engine.rootContext()->setContextProperty("AppInfo", &appInfo);
        engine.rootContext()->setContextProperty("FileTypes", &fileTypes);
        engine.rootContext()->setContextProperty("Updater", &updater);
        engine.rootContext()->setContextProperty("SmokeTest", smoke);
        engine.load(QUrl("qrc:/qml/Main.qml"));
        if (engine.rootObjects().isEmpty())
            return 2;
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        if (!window)
            return 2;
        chrome.attach(window);
        AppInfo::setWindowAppId(static_cast<quintptr>(window->winId()));
        QObject::connect(&state, &PlayerState::quitAfterPlaybackRequested, &app, &QCoreApplication::quit);
        if (smoke) {
            window->setWidth(1280);
            window->setHeight(720);
        }
        auto *video = window->findChild<MpvRenderItem *>("videoSurface");
        if (!video)
            return 2;
        video->attach(controller.handle());
        QObject::connect(&controller, &MpvController::shutdownRequested, &app, &QCoreApplication::quit);
        QStringList errors;
        QObject::connect(&controller, &MpvController::errorOccurred, &app, [&](const QString &error) {
            errors.append(error);
            qWarning().noquote() << error;
        });
        QObject::connect(video, &MpvRenderItem::rendererFailed, &app, [&](const QString &error) {
            qCritical().noquote() << "OpenGL renderer initialization failed:" << error;
            app.exit(3);
        });
        bool initialMediaOpened = false;
        QObject::connect(video, &MpvRenderItem::rendererReady, &app, [&] {
            window->setProperty("renderReady", true);
            if (initialMediaOpened)
                return;
            initialMediaOpened = true;
            if (smoke)
                controller.command({"set", "loop-file", "inf"});
            if (!parser.positionalArguments().isEmpty()) {
                // Ask the shell to size the window to this file once mpv
                // reports its display size (UI-PRD S1 window sizing).
                if (!smoke)
                    window->setProperty("pendingFit", true);
                state.openFiles(parser.positionalArguments());
            }
        });
        if (useSingleInstance) {
            QObject::connect(&singleInstance, &SingleInstance::activationRequested, &app,
                [&](const QStringList &files) {
                    QMetaObject::invokeMethod(window, "activatePlayer");
                    if (!files.isEmpty()) {
                        if (prefs.singleInstanceAction() == QStringLiteral("append")) {
                            if (!state.hasMedia())
                                window->setProperty("pendingFit", true);
                            state.enqueueFiles(files);
                        } else {
                            if (!state.hasMedia())
                                window->setProperty("pendingFit", true);
                            state.openFiles(files);
                        }
                    }
                });
        }

        // Video geometry arrives once the decoder and VO are configured; query
        // it directly as a fallback for the observed property.
        QTimer videoSizePoll;
        videoSizePoll.setInterval(100);
        QObject::connect(&videoSizePoll, &QTimer::timeout, &app, [&] {
            const auto params = controller.property("video-out-params").toMap();
            if (!params.isEmpty())
                state.setPreviewVideoSize(params.value("dw").toInt(),
                                          params.value("dh").toInt());
            if (state.videoWidth() > 0 && initialMediaOpened)
                videoSizePoll.stop();
        });
        QObject::connect(&controller, &MpvController::fileLoaded, window, [&] {
            // PlayerState has already classified this file. Re-evaluate even
            // for consecutive audio tracks after a manual exit from music mode.
            QMetaObject::invokeMethod(window, "mediaLoaded");
            if (state.audioOnly())
                videoSizePoll.stop();
            else
                videoSizePoll.start();
        });

        QString hwdec;
        QString mpvVersion;
        qint64 droppedFrames = 0;
        int positionEvents = 0;
        int loadedFiles = 0;
        bool allEventsOnGuiThread = true;
        bool sawPause = false;
        bool sawResume = false;
        bool sawSeek = false;
        QObject::connect(&controller, &MpvController::fileLoaded, &app, [&] { ++loadedFiles; });
        QObject::connect(&controller, &MpvController::propertyChanged, &app,
            [&](const QString &name, const QVariant &value) {
                allEventsOnGuiThread = allEventsOnGuiThread && QThread::currentThread() == app.thread();
                if (name == "hwdec-current") hwdec = value.toString();
                if (name == "mpv-version") mpvVersion = value.toString();
                if (name == "frame-drop-count") droppedFrames = value.toLongLong();
                if (name == "time-pos") {
                    ++positionEvents;
                    if (sawPause && state.paused() && qAbs(value.toDouble() - 2.0) < 0.1)
                        sawSeek = true;
                }
                if (name == "pause" && value.toBool()) sawPause = true;
                if (name == "pause" && !value.toBool() && sawPause) sawResume = true;
            });

        QElapsedTimer clock;
        clock.start();
        QVector<double> intervals;
        qint64 previousSwap = 0;
        qint64 sampleStart = 0;
        int sampleNewFrames = 0;
        const auto metrics = video->metrics();
        const auto swapConnection = QObject::connect(window, &QQuickWindow::frameSwapped, &app, [&] {
            const auto now = clock.nsecsElapsed();
            if (sampleStart > 0 && previousSwap > 0)
                intervals.append(static_cast<double>(now - previousSwap) / 1.0e6);
            previousSwap = now;
        }, Qt::QueuedConnection);

        if (smoke) {
            QTimer::singleShot(800, &app, [&] { controller.command({"set", "pause", "yes"}); });
            QTimer::singleShot(1000, &app, [&] { controller.command({"seek", "2", "absolute+exact"}); });
            QTimer::singleShot(1200, &app, [&] { controller.command({"set", "pause", "no"}); });
            QTimer::singleShot(2000, &app, [&] {
                sampleStart = clock.nsecsElapsed();
                previousSwap = 0;
                sampleNewFrames = metrics->newFrames.load();
            });
            QTimer::singleShot(10000, &app, [&] {
                QObject::disconnect(swapConnection);
                const double elapsed = static_cast<double>(clock.nsecsElapsed() - sampleStart) / 1.0e9;
                const double videoFps = (metrics->newFrames.load() - sampleNewFrames) / elapsed;
                const double uiFps = static_cast<double>(intervals.size()) / elapsed;
                std::sort(intervals.begin(), intervals.end());
                const double p95 = intervals.isEmpty() ? 1.0e9
                    : intervals[static_cast<qsizetype>(static_cast<double>(intervals.size() - 1) * 0.95)];
                const bool imageSaved = window->grabWindow().save(parser.value("screenshot"));
                const bool passed = errors.isEmpty() && loadedFiles > 0 && positionEvents > 30
                    && allEventsOnGuiThread && sawPause && sawResume && sawSeek
                    && metrics->renderErrors.load() == 0 && metrics->renderThreadIsSeparate.load()
                    && videoFps >= 57.0 && uiFps >= 57.0 && p95 < 30.0 && imageSaved;
                const QJsonObject report{
                    {"milestone", "UI preview"}, {"passed", passed}, {"qt", qVersion()},
                    {"mpv", mpvVersion}, {"hwdec", hwdec},
                    {"graphicsApi", "OpenGL"}, {"blur", true}, {"sampleSeconds", elapsed},
                    {"newVideoFramesPerSecond", videoFps}, {"uiSwapsPerSecond", uiFps},
                    {"swapIntervalP95Ms", p95}, {"droppedFrames", droppedFrames},
                    {"renderCalls", metrics->renderCalls.load()},
                    {"renderErrors", metrics->renderErrors.load()},
                    {"separateRenderThread", metrics->renderThreadIsSeparate.load()},
                    {"eventsOnGuiThread", allEventsOnGuiThread}, {"positionEvents", positionEvents},
                    {"pauseObserved", sawPause}, {"resumeObserved", sawResume}, {"seekObserved", sawSeek},
                    {"screenshotSaved", imageSaved}, {"errors", QJsonArray::fromStringList(errors)}
                };
                QSaveFile file(parser.value("report"));
                const auto json = QJsonDocument(report).toJson(QJsonDocument::Indented);
                const bool reportSaved = file.open(QIODevice::WriteOnly)
                    && file.write(json) == json.size() && file.commit();
                controller.command({"stop"});
                app.exit(passed && reportSaved ? 0 : 4);
            });
        }
        window->show();
        if (geometryReport) {
            // QA hook: wait for load + the fit animation, then record what the
            // shell decided. Used by tests/geometry.ps1.
            QTimer::singleShot(3000, &app, [&] {
                const auto screen = window->screen() ? window->screen()->availableGeometry()
                                                      : QRect();
                auto *music = window->findChild<QQuickWindow *>("musicWindow");
                auto *activePlayer = music && music->isVisible() ? music : window;
                const QJsonObject report{
                    {"file", parser.positionalArguments().value(0)},
                    {"audioOnly", state.audioOnly()},
                    {"musicMode", activePlayer != window},
                    {"mainVisible", window->isVisible()},
                    {"artist", state.artist()},
                    {"album", state.album()},
                    {"hasArtwork", !state.artworkUrl().isEmpty()},
                    {"videoWidth", state.videoWidth()},
                    {"videoHeight", state.videoHeight()},
                    {"videoAspect", state.videoAspect()},
                    {"duration", state.duration()},
                    {"position", state.position()},
                    {"hasMedia", state.hasMedia()},
                    {"loadedFiles", loadedFiles},
                    {"windowX", window->x()},
                    {"windowY", window->y()},
                    {"windowWidth", window->width()},
                    {"windowHeight", window->height()},
                    {"chromeHeight", window->property("chromeHeight").toInt()},
                    {"surfaceHeight", video->height()},
                    {"lockAspect", window->property("lockAspect").toBool()},
                    {"screenWidth", screen.width()},
                    {"screenHeight", screen.height()},
                    {"screenX", screen.x()},
                    {"screenY", screen.y()}
                };
                QSaveFile file(parser.value("geometry-report"));
                const auto json = QJsonDocument(report).toJson(QJsonDocument::Indented);
                const bool saved = file.open(QIODevice::WriteOnly)
                    && file.write(json) == json.size() && file.commit();
                if (parser.isSet("screenshot"))
                    activePlayer->grabWindow().save(parser.value("screenshot"));
                controller.command({"stop"});
                app.exit(saved ? 0 : 3);
            });
        }
        const int result = app.exec();
        if (!smoke && !geometryReport && state.hasMedia()
            && prefs.resumeBehavior() == QStringLiteral("always")) {
            controller.command({QStringLiteral("write-watch-later-config")});
        }
        controller.command({"stop"});
        return result;
    } catch (const std::exception &error) {
        std::fprintf(stderr, "Lumina startup failed: %s\n", error.what());
        return 1;
    }
}
