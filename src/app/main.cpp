#include "core/MpvController.h"
#include "core/MpvRenderItem.h"
#include "core/PlayerState.h"
#include "WindowChrome.h"

#include <QCommandLineParser>
#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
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
    QCoreApplication::setApplicationName("Lumina");
    QCoreApplication::setApplicationVersion("0.1.0-ui-preview");
    QCommandLineParser parser;
    parser.setApplicationDescription("Lumina — a minimal desktop media player");
    parser.addHelpOption();
    parser.addVersionOption();
    parser.addOption({"smoke-test", "Run the 10-second visible M0 acceptance probe."});
    parser.addOption({"report", "Write probe results as JSON.", "path", "m0-report.json"});
    parser.addOption({"screenshot", "Save the composited QML/video frame.", "path", "m0-blur.png"});
    parser.addPositionalArgument("file", "Local video to play.", "[file]");
    parser.process(app);
    const bool smoke = parser.isSet("smoke-test");
    if (smoke && parser.positionalArguments().isEmpty()) {
        std::fprintf(stderr, "--smoke-test requires a generated 60 fps file.\n");
        return 2;
    }

    try {
        // Destruction order: QML window/renderer, state, controller/core.
        MpvController controller;
        PlayerState state(controller);
        WindowChrome chrome;
        QQmlApplicationEngine engine;
        qmlRegisterType<MpvRenderItem>("Lumina", 1, 0, "MpvRenderItem");
        engine.rootContext()->setContextProperty("Player", &state);
        engine.rootContext()->setContextProperty("Chrome", &chrome);
        engine.rootContext()->setContextProperty("SmokeTest", smoke);
        engine.load(QUrl("qrc:/qml/Main.qml"));
        if (engine.rootObjects().isEmpty())
            return 2;
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        if (!window)
            return 2;
        chrome.attach(window);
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
            if (!parser.positionalArguments().isEmpty())
                state.openFile(parser.positionalArguments().first());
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
        const int result = app.exec();
        controller.command({"stop"});
        return result;
    } catch (const std::exception &error) {
        std::fprintf(stderr, "Lumina startup failed: %s\n", error.what());
        return 1;
    }
}
