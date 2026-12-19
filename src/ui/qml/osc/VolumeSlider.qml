import QtQuick
import QtQuick.Controls
import ".."

Slider {
    id: control
    implicitWidth: 64
    implicitHeight: 32
    focusPolicy: Qt.StrongFocus
    from: 0
    to: typeof Prefs !== "undefined" ? Prefs.maxVolume : 100
    stepSize: 1
    leftPadding: 6
    rightPadding: 6
    Accessible.name: qsTr("Volume")
    Binding { target: control; property: "value"; value: Player.volume; when: !control.pressed }
    onMoved: Player.setVolume(value)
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
            color: Player.muted ? Theme.mutedText : Theme.elapsed
        }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * control.availableWidth - width / 2
        y: (control.height - height) / 2
        width: 12
        height: 12
        radius: 6
        color: control.pressed || control.hovered ? "#FFFFFF" : "#DDDDDF"
        border.width: control.visualFocus ? 2 : 0
        border.color: Theme.mutedText
    }
}
