import QtQuick
import "qrc:/qml/windows" as Windows

Windows.WelcomeWindow {
    id: window
    visible: true
    recentFiles: [
        { title: "globe.mp4", path: "C:/Videos/globe.mp4", resumePercent: 23 },
        { title: "city.mp4", path: "C:/Videos/city.mp4", resumePercent: 78 },
        { title: "concert.flac", path: "C:/Music/concert.flac", resumePercent: 0 }
    ]
    onOpenRequested: function(path) { console.log("open", path) }
}
