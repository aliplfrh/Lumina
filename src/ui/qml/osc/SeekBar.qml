import QtQuick
import QtQuick.Controls
import ".."

Slider {
    id: control
    property bool dirtySeek: false
    from: 0
    to: Math.max(Player.duration, 0.01)
    stepSize: 1
    implicitHeight: 24
    focusPolicy: Qt.StrongFocus
    leftPadding: 1
    rightPadding: 1
    enabled: Player.duration > 0
    Accessible.name: qsTr("Playback position")
    Accessible.role: Accessible.Slider
    Binding { target: control; property: "value"; value: Player.position; when: !control.pressed }
    onMoved: {
        if (pressed) dirtySeek = true
        else Player.seek(value, true)
    }
    onPressedChanged: {
        if (!pressed) {
            dirtySeek = false
            Player.seek(value, true)
        }
    }
    Timer {
        interval: 45
        running: control.pressed
        repeat: true
        onTriggered: {
            if (control.dirtySeek) {
                Player.seek(control.value, false)
                control.dirtySeek = false
            }
        }
    }
    background: Rectangle {
        x: control.leftPadding
        y: (control.height - height) / 2
        width: control.availableWidth
        height: 3
        radius: 1.5
        color: Theme.track
        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.elapsed
        }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * control.availableWidth - width / 2
        y: (control.height - height) / 2
        width: control.pressed ? 3 : 2
        height: 12
        radius: 1
        color: "#F0F0F2"
        border.width: control.visualFocus ? 1 : 0
        border.color: "#FFFFFF"
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    ToolTip {
        visible: hover.hovered && control.enabled
        delay: 0
        y: -height - 3
        x: Math.max(0, Math.min(control.width - width, hover.point.position.x - width / 2))
        contentItem: Text {
            text: Player.formatTime(control.valueAt(Math.max(0, Math.min(1,
                (hover.point.position.x - control.leftPadding) / control.availableWidth))))
            color: Theme.text
            font.pixelSize: 11
            font.features: { "tnum": 1 }
        }
        background: Rectangle { radius: 5; color: Theme.menuBg; border.color: "#30FFFFFF" }
    }
}
