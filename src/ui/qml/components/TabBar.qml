import QtQuick
import QtQuick.Controls as Controls
import ".."

Rectangle {
    id: control
    property var model: []
    property int currentIndex: 0
    signal activated(int index)

    height: Metrics.sidebarHeaderHeight
    color: Theme.bgPanel
    border.width: Metrics.hairline
    border.color: Theme.stroke

    Row {
        anchors.fill: parent
        Repeater {
            model: control.model
            delegate: Controls.ToolButton {
                id: tab
                required property var modelData
                required property int index
                width: Math.max(58, control.width / Math.max(1, control.model.length))
                height: control.height
                text: typeof modelData === "string" ? modelData : modelData.label || ""
                display: Controls.AbstractButton.TextUnderIcon
                icon.source: typeof modelData === "string" || !modelData.glyph ? ""
                             : "qrc:/icons/" + modelData.glyph + ".svg"
                icon.width: Metrics.iconSize
                icon.height: Metrics.iconSize
                icon.color: tab.checked ? Theme.accent : Theme.textSecondary
                font.pixelSize: Metrics.fontCaption
                checkable: true
                checked: index === control.currentIndex
                onClicked: {
                    control.currentIndex = index
                    control.activated(index)
                }
                Accessible.name: text
                background: Rectangle {
                    color: tab.checked ? Theme.bgControlPressed : "transparent"
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - Metrics.space3
                        height: Metrics.focusRing
                        radius: Metrics.focusRing
                        color: tab.checked ? Theme.accent : "transparent"
                    }
                }
            }
        }
    }
}
