import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

Item {
    id: control
    property bool fullscreen: false
    property bool showRemaining: false
    readonly property bool hovered: hover.hovered
    readonly property bool interacting: seek.pressed || volume.pressed
    signal fullscreenRequested()
    signal pipRequested()
    signal tracksRequested()
    signal playlistRequested()
    signal settingsRequested()

    objectName: "dockedOSC"
    height: Metrics.dockedOscHeight
    readonly property int toolbarIconSize: width < 420 ? 15 : 18

    HoverHandler { id: hover }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgPanel
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: control.width < 420 ? 4 : 8
        anchors.rightMargin: control.width < 420 ? 4 : 8
        spacing: control.width < 420 ? 0 : 2

        IconButton {
            Layout.preferredWidth: control.width < 420 ? 28 : 32
            glyph: Player.muted || Player.volume === 0 ? "muted" : "volume"
            label: Player.muted ? qsTr("Unmute") : qsTr("Mute")
            glyphSize: control.width < 420 ? 16 : 18
            onClicked: Player.toggleMute()
        }
        VolumeSlider {
            id: volume
            Layout.preferredWidth: control.width >= 560 ? 64 : 0
            visible: control.width >= 560
            Layout.alignment: Qt.AlignVCenter
        }
        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 24
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            color: Theme.stroke
            visible: control.width >= 560
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 28 : 34
            glyph: "rewind"
            glyphSize: control.width < 420 ? 17 : 21
            label: qsTr("Back 10 seconds")
            enabled: Player.hasMedia
            onClicked: Player.seekRelative(-10)
            onPressAndHold: Player.nextFile(true)
        }
        IconButton {
            objectName: "playPauseButton"
            Layout.preferredWidth: control.width < 420 ? 32 : 40
            glyph: Player.paused ? "play" : "pause"
            glyphSize: control.width < 420 ? 21 : 25
            label: Player.paused ? qsTr("Play") : qsTr("Pause")
            enabled: Player.hasMedia
            onClicked: Player.togglePause()
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 28 : 34
            glyph: "forward"
            glyphSize: control.width < 420 ? 17 : 21
            label: qsTr("Forward 10 seconds")
            enabled: Player.hasMedia
            onClicked: Player.seekRelative(10)
            onPressAndHold: Player.nextFile()
        }

        Text {
            Layout.preferredWidth: 42
            visible: control.width >= 480
            text: Player.formatTime(seek.pressed ? seek.value : Player.position)
            color: Theme.secondaryText
            font.pixelSize: 11
            font.features: { "tnum": 1 }
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignRight
        }
        SeekBar {
            id: seek
            objectName: "seekBar"
            Layout.fillWidth: true
            Layout.minimumWidth: control.width < 420 ? 16 : 32
            Layout.preferredHeight: 28
        }
        ToolButton {
            id: remaining
            objectName: "remainingTime"
            Layout.preferredWidth: control.width >= 480 ? 48 : control.width < 420 ? 40 : 30
            Layout.preferredHeight: 32
            padding: 0
            text: control.showRemaining ? qsTr("Show total time") : qsTr("Show remaining time")
            Accessible.name: text
            onClicked: if (typeof Prefs !== "undefined") Prefs.showRemaining = !Prefs.showRemaining; else control.showRemaining = !control.showRemaining
            background: Rectangle { color: remaining.hovered ? Theme.hoverBg : "transparent"; radius: 3 }
            contentItem: Text {
                text: control.showRemaining
                    ? "−" + Player.formatTime(Player.duration - Player.position)
                    : Player.formatTime(Player.duration)
                color: Theme.secondaryText
                font.pixelSize: 11
                font.features: { "tnum": 1 }
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideLeft
            }
        }
        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 24
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            color: Theme.stroke
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 22 : control.width >= 560 ? 30 : 28
            glyph: control.fullscreen ? "restore" : "fullscreen"
            glyphSize: control.toolbarIconSize
            label: control.fullscreen ? qsTr("Exit fullscreen") : qsTr("Fullscreen")
            onClicked: control.fullscreenRequested()
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 22 : control.width >= 560 ? 30 : 28
            glyph: "pip"
            glyphSize: control.toolbarIconSize
            label: qsTr("Picture in picture")
            onClicked: control.pipRequested()
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 22 : control.width >= 560 ? 30 : 28
            glyph: "tracks"
            glyphSize: control.toolbarIconSize
            label: qsTr("Audio and subtitles")
            onClicked: control.tracksRequested()
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 22 : control.width >= 560 ? 30 : 28
            glyph: "playlist"
            glyphSize: control.toolbarIconSize
            label: qsTr("Playlist")
            onClicked: control.playlistRequested()
        }
        IconButton {
            Layout.preferredWidth: control.width < 420 ? 22 : control.width >= 560 ? 30 : 28
            glyph: "settings"
            glyphSize: control.toolbarIconSize
            label: qsTr("Playback settings")
            onClicked: control.settingsRequested()
        }
    }
}
