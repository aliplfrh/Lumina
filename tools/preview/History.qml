import QtQuick
import "qrc:/qml/windows" as Windows

Windows.HistoryWindow {
    visible: true
    entries: [
        { title: "globe.mp4", path: "C:/Videos/globe.mp4", lastPlayed: "2 hours ago", resumePercent: 23 },
        { title: "city.mp4", path: "C:/Videos/city.mp4", lastPlayed: "yesterday", resumePercent: 78 },
        { title: "concert.flac", path: "C:/Music/concert.flac", lastPlayed: "3 days ago", resumePercent: 0 }
    ]
}
