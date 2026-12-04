import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Effects
import Lumina 1.0

ApplicationWindow {
    id: window
    width: 1280
    height: 720
    minimumWidth: 480
    minimumHeight: 300
    visible: false
    color: Theme.windowBg
    title: Player.title ? Player.title + " — Lumina M0" : qsTr("Lumina — M0 rendering spike")
    property bool renderReady: false
    property bool blurEnabled: true
    font.family: Theme.fontFamily
    palette.window: "#1C1C1E"
    palette.button: "#353538"
    palette.buttonText: Theme.text
    palette.text: Theme.text
    palette.highlight: Theme.accent

    MpvRenderItem {
        id: video
        objectName: "videoSurface"
        anchors.fill: parent
    }

    Column {
        anchors.centerIn: parent
        spacing: 14
        visible: Player.duration === 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Lumina")
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 38
            font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Open a video to test the rendering pipeline")
            color: Theme.mutedText
            font.pixelSize: 14
        }
        Button {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Open video")
            enabled: window.renderReady
            onClicked: fileDialog.open()
            Accessible.name: text
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 20
        width: statusText.width + 24
        height: 30
        radius: 6
        color: "#C01C1C1E"
        Text {
            id: statusText
            anchors.centerIn: parent
            text: qsTr("M0  /  OpenGL + libmpv + live blur")
            color: Theme.secondaryText
            font.pixelSize: 11
        }
    }

    Item {
        id: panel
        objectName: "blurPanel"
        width: Math.min(Theme.oscMaxWidth, Math.max(Theme.oscMinWidth, window.width * Theme.oscWidthRatio))
        height: Theme.oscHeight
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.oscBottomMargin

        ShaderEffectSource {
            id: capture
            sourceItem: video
            sourceRect: Qt.rect(panel.x, panel.y, panel.width, panel.height)
            textureSize: Qt.size(Math.ceil(panel.width / Theme.blurDownsample),
                                 Math.ceil(panel.height / Theme.blurDownsample))
            live: window.blurEnabled
            hideSource: false
            visible: false
        }
        Rectangle {
            id: roundedMask
            anchors.fill: parent
            radius: Theme.oscRadius
            color: "white"
            layer.enabled: true
            visible: false
        }
        MultiEffect {
            objectName: "liveBlur"
            anchors.fill: parent
            source: capture
            blurEnabled: true
            blur: 1.0
            blurMax: Theme.oscBlurRadius
            autoPaddingEnabled: false
            maskEnabled: true
            maskSource: roundedMask
            visible: window.blurEnabled
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.oscRadius
            color: Theme.oscBg
            border.width: 1
            border.color: Theme.oscBorder
        }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: Theme.oscPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Button {
                text: Player.paused ? qsTr("Play") : qsTr("Pause")
                enabled: Player.duration > 0
                onClicked: Player.togglePause()
                Accessible.name: text
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Text {
                    text: qsTr("LIVE VIDEO · FROSTED QML")
                    color: Theme.text
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                Text {
                    text: qsTr("%1 / %2 s").arg(Player.position.toFixed(2)).arg(Player.duration.toFixed(2))
                    color: Theme.secondaryText
                    font.pixelSize: 11
                }
            }
        }
        Button {
            anchors.right: parent.right
            anchors.rightMargin: Theme.oscPadding
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Open")
            enabled: window.renderReady
            onClicked: fileDialog.open()
            Accessible.name: qsTr("Open a video")
        }
    }

    Text {
        anchors.top: parent.top
        anchors.topMargin: 70
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 80
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        text: Player.error
        color: "#FFB3B3"
        visible: text.length > 0
    }
    FileDialog {
        id: fileDialog
        title: qsTr("Open a video")
        onAccepted: Player.openFile(selectedFile.toString())
    }
    Shortcut { sequence: "Space"; onActivated: Player.togglePause() }
    Shortcut { sequence: "Ctrl+O"; onActivated: fileDialog.open() }
}
