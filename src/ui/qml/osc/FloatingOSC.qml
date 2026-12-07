import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import ".."

Item {
    id: control
    required property Item videoSource
    property bool blurEnabled: true
    property bool fullscreen: false
    property bool showRemaining: false
    readonly property bool hovered: hover.hovered
    readonly property bool interacting: seek.pressed || volume.pressed || activeFocus
    signal fullscreenRequested()
    signal pipRequested()
    signal tracksRequested()
    signal playlistRequested()
    signal settingsRequested()
    objectName: "floatingOSC"
    height: Metrics.oscHeight

    HoverHandler { id: hover }
    ShaderEffectSource {
        id: capture
        sourceItem: control.videoSource
        sourceRect: Qt.rect(control.x - control.videoSource.x,
                            control.y - control.videoSource.y, control.width, control.height)
        textureSize: Qt.size(Math.ceil(control.width / Theme.blurDownsample),
                             Math.ceil(control.height / Theme.blurDownsample))
        live: control.visible && control.opacity > 0 && control.blurEnabled
        visible: false
    }
    Rectangle {
        id: mask
        width: control.width
        height: control.height
        radius: Metrics.radiusOSC
        color: "white"
        layer.enabled: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: capture
        blurEnabled: true
        blur: 1.0
        blurMax: Metrics.oscBlurRadius
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
        visible: control.blurEnabled && control.opacity > 0
    }
    Rectangle {
        anchors.fill: parent
        color: control.blurEnabled ? Theme.oscBg : "#EE1C1C1E"
        radius: Metrics.radiusOSC
        border.width: 1
        border.color: Theme.stroke
    }

    Item {
        x: Metrics.oscPadding - 3
        y: 5
        width: parent.width - 2 * x
        height: 40
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            IconButton {
                glyph: Player.muted || Player.volume === 0 ? "muted" : "volume"
                label: Player.muted ? qsTr("Unmute") : qsTr("Mute")
                glyphSize: 18
                onClicked: Player.toggleMute()
            }
            VolumeSlider { id: volume; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            anchors.centerIn: parent
            spacing: 0
            IconButton {
                width: 36
                glyph: "rewind"
                glyphSize: 23
                label: qsTr("Back 10 seconds")
                enabled: Player.hasMedia
                onClicked: Player.seekRelative(-10)
                onPressAndHold: Player.nextFile(true)
            }
            IconButton {
                objectName: "playPauseButton"
                width: 44
                height: 40
                glyph: Player.paused ? "play" : "pause"
                glyphSize: 28
                label: Player.paused ? qsTr("Play") : qsTr("Pause")
                enabled: Player.hasMedia
                onClicked: Player.togglePause()
            }
            IconButton {
                width: 36
                glyph: "forward"
                glyphSize: 23
                label: qsTr("Forward 10 seconds")
                enabled: Player.hasMedia
                onClicked: Player.seekRelative(10)
                onPressAndHold: Player.nextFile()
            }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            IconButton {
                glyph: control.fullscreen ? "restore" : "fullscreen"
                label: control.fullscreen ? qsTr("Exit fullscreen") : qsTr("Fullscreen")
                onClicked: control.fullscreenRequested()
            }
            IconButton {
                glyph: "pip"
                label: qsTr("Picture in picture")
                onClicked: control.pipRequested()
            }
            IconButton {
                glyph: "tracks"
                label: qsTr("Audio and subtitles")
                onClicked: control.tracksRequested()
            }
            IconButton {
                glyph: "playlist"
                label: qsTr("Playlist")
                onClicked: control.playlistRequested()
            }
            IconButton {
                glyph: "settings"
                label: qsTr("Playback settings")
                onClicked: control.settingsRequested()
            }
        }
    }

    Text {
        id: elapsed
        x: Metrics.oscPadding + 2
        y: 48
        height: 18
        text: Player.formatTime(seek.pressed ? seek.value : Player.position)
        color: Theme.secondaryText
        font.pixelSize: 11
        font.features: { "tnum": 1 }
        verticalAlignment: Text.AlignVCenter
    }
    SeekBar {
        id: seek
        objectName: "seekBar"
        y: 45
        anchors.left: elapsed.right
        anchors.leftMargin: 10
        anchors.right: remaining.left
        anchors.rightMargin: 10
    }
    ToolButton {
        id: remaining
        objectName: "remainingTime"
        anchors.right: parent.right
        anchors.rightMargin: Metrics.oscPadding
        y: 45
        height: 24
        width: Math.max(34, timeText.implicitWidth)
        padding: 0
        text: control.showRemaining ? qsTr("Show total time") : qsTr("Show remaining time")
        Accessible.name: text
        onClicked: if (typeof Prefs !== "undefined") Prefs.showRemaining = !Prefs.showRemaining; else control.showRemaining = !control.showRemaining
        background: Rectangle { color: remaining.hovered ? Theme.hoverBg : "transparent"; radius: 3 }
        contentItem: Text {
            id: timeText
            text: control.showRemaining ? "−" + Player.formatTime(Player.duration - Player.position)
                                        : Player.formatTime(Player.duration)
            color: Theme.secondaryText
            font.pixelSize: 11
            font.features: { "tnum": 1 }
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
        }
    }
}
