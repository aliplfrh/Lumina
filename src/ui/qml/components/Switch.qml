import QtQuick
import QtQuick.Controls as Controls
import ".."

/* macOS-like pill, 36 x 20. */
Controls.Switch {
    id: control
    implicitWidth: 36
    implicitHeight: 20
    padding: 0
    focusPolicy: Qt.StrongFocus

    Accessible.name: control.text || "Toggle"
    Accessible.role: Accessible.CheckBox
    Accessible.checked: control.checked

    indicator: Rectangle {
        x: control.checked ? control.width - width - Metrics.hairline : Metrics.hairline
        y: (control.height - height) / 2
        width: 18
        height: 18
        radius: 9
        color: Theme.textPrimary
        Behavior on x { NumberAnimation { duration: Metrics.hoverMs } }
    }
    background: Rectangle {
        radius: height / 2
        color: control.checked ? Theme.accent : Theme.bgControlPressed
        border.width: control.visualFocus ? Metrics.focusRing : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: Metrics.hoverMs } }
    }
}
