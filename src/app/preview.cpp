#include "core/MpvRenderItem.h"
#include "core/PlayerState.h"
#include "core/Preferences.h"
#include "core/UpdateChecker.h"
#include "AppInfo.h"
#include "FileAssociations.h"
#include "WindowChrome.h"

#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlError>
#include <QSGRendererInterface>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QScreen>
#include <QTimer>
#include <QUrl>
#include <QVariantMap>
#include <QVariantList>
#include <cstdio>

int main(int argc, char **argv)
{
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QQuickStyle::setStyle("Basic");
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("Lumina");
    QCoreApplication::setApplicationName("Lumina UI preview");
    QCoreApplication::setApplicationVersion("0.1.4");
    AppInfo::initUiFont();
    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addOption({"size", "Window size in WxH.", "WxH", "1280x720"});
    parser.addOption({"video", "Preview video display size in WxH (aspect lock, fit).", "WxH", "1280x720"});
    parser.addOption({"screenshot", "Save the rendered surface and exit.", "path"});
    parser.addOption({"docked", "Preview the docked controller."});
    parser.addOption({"mini", "Collapse the Music Mode artwork and playlist."});
    parser.addPositionalArgument("qml", "Preview QML file.", "[qml]");
    parser.process(app);

    const QStringList positional = parser.positionalArguments();
    const QString qmlFile = positional.isEmpty() ? QStringLiteral("qrc:/preview/Gallery.qml") : positional.first();
    const auto sizeText = parser.value("size");
    const auto sizeParts = sizeText.split('x');
    const int width = sizeParts.size() == 2 ? sizeParts.at(0).toInt() : 1280;
    const int height = sizeParts.size() == 2 ? sizeParts.at(1).toInt() : 720;

    PlayerState player;
    const bool welcome = qmlFile == "qrc:/preview/Welcome.qml";
    player.setPreviewHasMedia(!welcome);
    player.setPreviewTitle("globe.mp4");
    player.setPreviewDuration(31);
    player.setPreviewPosition(8);
    player.setPreviewPaused(true);
    player.setPreviewVolume(64);
    player.setPreviewSpeed(1);
    // 16:9 preview; pass --video WxH to preview a portrait or scope video.
    const auto videoText = parser.value("video").split('x');
    const int videoW = videoText.size() == 2 ? videoText.at(0).toInt() : 1280;
    const int videoH = videoText.size() == 2 ? videoText.at(1).toInt() : 720;
    player.setPreviewVideoSize(videoW, videoH);

    QVariantList playlist;
    playlist.append(QVariantMap{{"title", "globe.mp4"}, {"label", "globe.mp4"},
                                {"duration", 31.0}, {"current", true}});
    playlist.append(QVariantMap{{"title", "city.mp4"}, {"label", "city.mp4"},
                                {"duration", 125.0}, {"current", false}});
    playlist.append(QVariantMap{{"title", "concert.flac"}, {"label", "concert.flac"},
                                {"duration", 224.0}, {"current", false}});
    player.setPreviewPlaylist(playlist);

    QVariantList tracks;
    tracks.append(QVariantMap{{"type", "audio"}, {"id", 1}, {"selected", true},
                              {"label", "AAC · 2 ch · eng"}});
    tracks.append(QVariantMap{{"type", "audio"}, {"id", 2}, {"selected", false},
                              {"label", "AC3 · 6 ch · jpn"}});
    tracks.append(QVariantMap{{"type", "sub"}, {"id", 1}, {"selected", true},
                              {"label", "English · eng"}});
    tracks.append(QVariantMap{{"type", "sub"}, {"id", 2}, {"selected", false},
                              {"label", "Indonesian · ind"}});
    player.setPreviewTracks(tracks);

    Preferences prefs(nullptr, QString(), true);
    if (parser.isSet("docked"))
        prefs.setOscPosition("docked");
    if (welcome) {
        prefs.addRecentFile("C:/Music/Concert.flac");
        prefs.addRecentFile("C:/Videos/City at night.mkv");
        prefs.addRecentFile("C:/Videos/Coastline.mp4");
    }
    player.setPreferences(&prefs);
    WindowChrome chrome;
    AppInfo appInfo;
    FileAssociations fileTypes;
    UpdateChecker updater(QCoreApplication::applicationVersion());
    QQmlApplicationEngine engine;
    qmlRegisterType<MpvRenderItem>("Lumina", 1, 0, "MpvRenderItem");
    engine.rootContext()->setContextProperty("Player", &player);
    engine.rootContext()->setContextProperty("Prefs", &prefs);
    engine.rootContext()->setContextProperty("Chrome", &chrome);
    engine.rootContext()->setContextProperty("AppInfo", &appInfo);
    engine.rootContext()->setContextProperty("FileTypes", &fileTypes);
    engine.rootContext()->setContextProperty("Updater", &updater);
    engine.rootContext()->setContextProperty("SmokeTest", false);
    engine.rootContext()->setContextProperty("PreviewMode", true);
    QQmlComponent component(&engine, QUrl(qmlFile));
    if (component.isError()) {
        for (const QQmlError &error : component.errors())
            std::fprintf(stderr, "QML %s:%d: %s\n", qPrintable(error.url().toString()),
                         error.line(), qPrintable(error.description()));
        return 2;
    }
    QObject *root = component.create();
    if (!root) {
        std::fprintf(stderr, "Could not create preview: %s\n", qPrintable(qmlFile));
        return 2;
    }
    root->setParent(&engine);
    auto *window = qobject_cast<QQuickWindow *>(root);
    if (!window) {
        std::fprintf(stderr, "Preview root is not a window: %s\n", qPrintable(qmlFile));
        return 2;
    }
    chrome.attach(window);
    if (parser.isSet("mini")) {
        window->setProperty("playlistVisible", false);
        window->setProperty("artworkVisible", false);
    }
    window->resize(width, height);
    window->show();
    if (qEnvironmentVariableIsSet("LUMINA_PREVIEW_DEBUG")) {
        const auto children = window->findChildren<QQuickItem *>();
        for (QQuickItem *child : children) {
            if (child->objectName().startsWith("videoSurface") || child->objectName().startsWith("floatingOSC")
                || child->objectName().startsWith("titleBar")) {
                std::fprintf(stderr, "DEBUG %s x=%f y=%f w=%f h=%f visible=%d\n",
                             qPrintable(child->objectName()), child->x(), child->y(),
                             child->width(), child->height(), child->isVisible());
            }
        }
    }

    if (parser.isSet("screenshot")) {
        const QString path = parser.value("screenshot");
        QTimer::singleShot(350, &app, [window, path, &app] {
            const auto image = window->grabWindow();
            if (!image.save(path)) {
                std::fprintf(stderr, "Could not save preview screenshot: %s\n", qPrintable(path));
                app.exit(3);
                return;
            }
            app.exit(0);
        });
    }
    return app.exec();
}
