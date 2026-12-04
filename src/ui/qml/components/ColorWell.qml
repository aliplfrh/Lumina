import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import ".."

Controls.Button {
    id: well
    property color value: "#FFFFFF"
    property string label: qsTr("Colour")
    signal colorChanged(color value)

    implicitWidth: 36
    implicitHeight: Metrics.hitMedium
    padding: Metrics.hairline
    display: Controls.AbstractButton.IconOnly

    Accessible.name: label + ": " + value.toString()

    contentItem: Rectangle {
        radius: Metrics.radiusControl - Metrics.hairline
        color: well.value
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
    background: Rectangle {
        radius: Metrics.radiusControl
        color: well.hovered ? Theme.bgControlHover : "transparent"
        border.width: well.visualFocus ? Metrics.focusRing : Metrics.hairline
        border.color: well.visualFocus ? Theme.accent : Theme.stroke
    }
    onClicked: colorDialog.open()

    ColorDialog {
        id: colorDialog
        title: well.label
        selectedColor: well.value
        onAccepted: {
            well.value = selectedColor
            well.colorChanged(selectedColor)
        }
    }
}
