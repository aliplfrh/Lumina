import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.ToolButton {
    id: control

    property string glyph: ""
    property string label: ""
    property int glyphSize: Metrics.iconSize
    property bool accentWhenChecked: true
    property bool useCompactHitArea: false
    property bool forceHover: false
    property alias tooltip: tooltipLabel.text

    implicitWidth: useCompactHitArea ? Metrics.hitSmall : Metrics.hitMedium
    implicitHeight: useCompactHitArea ? Metrics.hitSmall : Metrics.hitMedium
    padding: 0
    display: Controls.AbstractButton.IconOnly
    text: label
    checkable: false
    focusPolicy: Qt.StrongFocus

    icon.source: glyph ? "qrc:/icons/" + glyph + ".svg" : ""
    icon.width: glyphSize
    icon.height: glyphSize
    icon.color: !control.enabled ? Theme.iconDisabled
               : control.checked && control.accentWhenChecked ? Theme.accent
               : control.hovered || control.forceHover || control.visualFocus ? Theme.iconHover
               : Theme.iconColor

    Accessible.name: label
    Accessible.role: Accessible.Button
    Accessible.checkable: control.checkable
    Accessible.checked: control.checked

    background: Rectangle {
        radius: Metrics.radiusControl
        color: control.down ? Theme.bgControlPressed
             : control.hovered || control.forceHover ? Theme.bgControlHover
             : control.checked && control.accentWhenChecked ? Qt.rgba(
                   Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
             : "transparent"
        border.width: control.visualFocus ? Metrics.focusRing : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: Metrics.hoverMs } }
    }

    Controls.ToolTip {
        id: tooltip
        visible: (control.hovered || control.forceHover) && label !== ""
        delay: 500
        contentItem: Text {
            id: tooltipLabel
            text: label
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontSmall
        }
        background: Rectangle {
            color: Theme.menuBg
            radius: Metrics.radiusTooltip
            border.width: Metrics.hairline
            border.color: Theme.stroke
        }
    }
}
