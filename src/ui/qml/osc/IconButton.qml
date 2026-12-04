import QtQuick
import QtQuick.Controls
import ".."

ToolButton {
    id: control
    property string glyph
    property string label
    property int glyphSize: Theme.iconSize
    implicitWidth: 28
    implicitHeight: 36
    padding: 0
    text: label
    display: AbstractButton.IconOnly
    icon.source: "qrc:/icons/" + glyph + ".svg"
    icon.width: glyphSize
    icon.height: glyphSize
    icon.color: !enabled ? Theme.iconDisabled : hovered || visualFocus ? Theme.iconHover : Theme.iconColor
    Accessible.name: label
    focusPolicy: Qt.StrongFocus
    background: Rectangle {
        radius: 5
        color: control.down ? "#28FFFFFF" : control.hovered ? Theme.hoverBg : "transparent"
        border.width: control.visualFocus ? 1 : 0
        border.color: "#A0FFFFFF"
    }
    ToolTip {
        visible: control.hovered && control.enabled
        delay: 650
        text: control.label
        font.pixelSize: 11
        contentItem: Text { text: control.label; color: Theme.text; font.pixelSize: 11 }
        background: Rectangle { color: Theme.menuBg; radius: 5; border.color: "#30FFFFFF" }
    }
}
