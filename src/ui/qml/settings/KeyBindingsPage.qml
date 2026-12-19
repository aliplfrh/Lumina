import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Key bindings")
    subtitle: qsTr("Active keyboard shortcuts. Seek, speed, and volume step sizes can be adjusted in Controls.")

    readonly property int arrowSeek: page.prefs ? page.prefs.arrowSeek : 5
    readonly property int shiftSeek: page.prefs ? page.prefs.shiftSeek : 1
    readonly property string speedStepText: (page.prefs ? page.prefs.speedStep : 0.25).toFixed(2).replace(/0$/, "")
    readonly property int volumeStep: page.prefs ? page.prefs.volumeStep : 5

    component KeyCap: Rectangle {
        property string keyText: ""
        implicitWidth: Math.max(26, keyLabel.implicitWidth + Metrics.space2 * 2)
        implicitHeight: 24
        radius: Metrics.radiusControl
        color: Theme.bgControl
        border.width: Metrics.hairline
        border.color: Theme.stroke

        Text {
            id: keyLabel
            anchors.centerIn: parent
            text: parent.keyText
            color: Theme.textPrimary
            font.family: Metrics.fontMono
            font.pixelSize: Metrics.fontSmall
        }
    }

    component KeyDivider: Text {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        text: "/"
        color: Theme.textTertiary
        font.pixelSize: Metrics.fontSmall
    }

    PrefSection {
        title: qsTr("Playback")

        PrefRow {
            label: qsTr("Play / Pause")
            keywords: "space play pause toggle playback"
            KeyCap { keyText: "Space" }
        }
        PrefRow {
            label: qsTr("Mute / Unmute")
            keywords: "m mute audio silent"
            KeyCap { keyText: "M" }
        }
        PrefRow {
            label: qsTr("Volume up / down")
            caption: qsTr("Changes volume by ±%1%").arg(page.volumeStep)
            keywords: "up down volume louder quieter"
            KeyCap { keyText: "Up" }
            KeyDivider {}
            KeyCap { keyText: "Down" }
        }
        PrefRow {
            label: qsTr("Playback speed slower / faster")
            caption: qsTr("Adjusts speed in steps of ±%1×").arg(page.speedStepText)
            keywords: "speed slower faster bracket [ ]"
            KeyCap { keyText: "[" }
            KeyDivider {}
            KeyCap { keyText: "]" }
        }
        PrefRow {
            label: qsTr("Reset playback speed")
            caption: qsTr("Returns speed to 1×")
            keywords: "backspace reset speed normal 1x"
            KeyCap { keyText: "Backspace" }
        }
        PrefRow {
            label: qsTr("Step forward / backward one frame")
            keywords: "frame step next previous dot comma . ,"
            KeyCap { keyText: "." }
            KeyDivider {}
            KeyCap { keyText: "," }
        }
        PrefRow {
            label: qsTr("Take screenshot")
            caption: qsTr("Saves the current frame to your screenshot folder")
            keywords: "s screenshot capture snapshot frame"
            KeyCap { keyText: "S" }
        }
    }

    PrefSection {
        title: qsTr("Navigation")

        PrefRow {
            label: qsTr("Seek backward / forward")
            caption: qsTr("Jumps ±%1 s through the timeline").arg(page.arrowSeek)
            keywords: "left right seek jump skip arrow"
            KeyCap { keyText: "Left" }
            KeyDivider {}
            KeyCap { keyText: "Right" }
        }
        PrefRow {
            label: qsTr("Fine seek backward / forward")
            caption: qsTr("Jumps ±%1 s for precise positioning").arg(page.shiftSeek)
            keywords: "shift left right fine seek precise"
            KeyCap { keyText: "Shift+Left" }
            KeyDivider {}
            KeyCap { keyText: "Shift+Right" }
        }
        PrefRow {
            label: qsTr("Open file")
            keywords: "ctrl+o open file browse video"
            KeyCap { keyText: "Ctrl+O" }
        }
        PrefRow {
            label: qsTr("Open URL")
            keywords: "ctrl+u open url stream network link"
            KeyCap { keyText: "Ctrl+U" }
        }
    }

    PrefSection {
        title: qsTr("Window & panels")

        PrefRow {
            label: qsTr("Toggle fullscreen")
            keywords: "f fullscreen maximize"
            KeyCap { keyText: "F" }
        }
        PrefRow {
            label: qsTr("Picture-in-Picture")
            keywords: "p pip picture in picture mini"
            KeyCap { keyText: "P" }
        }
        PrefRow {
            label: qsTr("Toggle Music Mode")
            keywords: "music mode mini player audio ctrl+shift+m"
            KeyCap { keyText: "Ctrl+Shift+M" }
        }
        PrefRow {
            label: qsTr("Toggle always on top")
            keywords: "t stay on top float pin"
            KeyCap { keyText: "T" }
        }
        PrefRow {
            label: qsTr("Toggle playlist")
            keywords: "ctrl+l playlist sidebar queue"
            KeyCap { keyText: "Ctrl+L" }
        }
        PrefRow {
            label: qsTr("Quick video & audio settings")
            keywords: "ctrl+; quick settings equalizer video audio"
            KeyCap { keyText: "Ctrl+;" }
        }
        PrefRow {
            label: qsTr("Media inspector")
            keywords: "ctrl+i inspector info codec stats"
            KeyCap { keyText: "Ctrl+I" }
        }
        PrefRow {
            label: qsTr("Playback history")
            keywords: "ctrl+y history recent files"
            KeyCap { keyText: "Ctrl+Y" }
        }
        PrefRow {
            label: qsTr("Quit Lumina")
            keywords: "ctrl+q quit exit close"
            KeyCap { keyText: "Ctrl+Q" }
        }
    }
}
