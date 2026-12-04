import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Generic slider: 3 px track, 12 px round knob, double-click resets. */
Controls.Slider {
    id: control
    property real defaultValue: 0
    property string label: ""
    signal valueAdjusted(real value)

    implicitHeight: Metrics.hitMedium
    live: true
    stepSize: 1

    Accessible.name: label
    Accessible.role: Accessible.Slider
    Accessible.description: qsTr("Value %1").arg(control.value.toFixed(0))

    onMoved: valueAdjusted(value)

    background: Rectangle {
        x: control.leftPadding
        y: (control.height - height) / 2
        width: control.availableWidth
        height: Metrics.sliderTrack
        radius: height / 2
        color: Theme.track
        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: control.hovered ? Theme.textPrimary : Theme.elapsed
        }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * control.availableWidth - width / 2
        y: (control.height - height) / 2
        width: Metrics.sliderKnob
        height: Metrics.sliderKnob
        radius: width / 2
        color: control.down || control.hovered ? Theme.textPrimary : Theme.textSecondary
        border.width: control.visualFocus ? Metrics.focusRing : 0
        border.color: Theme.accent
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        propagateComposedEvents: true
        z: -1
        onDoubleClicked: control.value = control.defaultValue
    }
}
