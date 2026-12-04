import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Keyboard-navigable sidebar list with drag reorder. */
ListView {
    id: list
    property int currentIndex: -1
    property string emptyText: qsTr("Nothing here yet")
    property alias delegateComponent: list.delegate
    signal selected(int index)
    signal reorder(int from, int to)
    signal removeRequested(int index)

    clip: true
    focus: true
    spacing: Metrics.space1 / 2
    highlightMoveDuration: Metrics.hoverMs
    model: [] // supplied by the caller

    Keys.onUpPressed: decrementCurrentIndex()
    Keys.onDownPressed: incrementCurrentIndex()
    Keys.onReturnPressed: if (currentIndex >= 0) list.selected(currentIndex)
    Keys.onDeletePressed: if (currentIndex >= 0) list.removeRequested(currentIndex)

    delegate: Controls.ItemDelegate {
        id: row
        required property int index
        required property var modelData
        width: list.width
        height: Metrics.sidebarRowHeight
        highlighted: list.currentIndex === index
        Accessible.name: row.text
        Accessible.role: Accessible.ListItem
        Accessible.selected: row.highlighted
        text: typeof modelData === "string" ? modelData : modelData.label || modelData.title || ""
        onClicked: {
            list.currentIndex = index
            list.selected(index)
        }
        Drag.active: dragArea.drag.active
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2
        MouseArea {
            id: dragArea
            anchors.fill: parent
            drag.target: parent
            pressAndHoldInterval: Metrics.longPressMs
            onReleased: {
                if (Drag.active && row.index >= 0) {
                    // The caller resolves the visual drop index from its model.
                    list.reorder(row.index, list.indexAt(row.x, row.y))
                }
                Drag.drop()
            }
        }
        contentItem: Row {
            spacing: Metrics.space2
            anchors.verticalCenter: parent.verticalCenter
            Image {
                width: Metrics.iconSize
                height: Metrics.iconSize
                anchors.verticalCenter: parent.verticalCenter
                source: "qrc:/icons/reorder-handle.svg"
                opacity: dragArea.drag.active ? 0.9 : 0.35
            }
            Text {
                text: row.text
                color: row.highlighted ? Theme.textPrimary : Theme.textSecondary
                font.pixelSize: Metrics.fontBody
                elide: Text.ElideMiddle
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        background: Rectangle {
            radius: Metrics.radiusControl
            color: row.highlighted ? Theme.highlight
                 : row.hovered ? Theme.bgControlHover : "transparent"
        }
    }

    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: list.emptyText
        color: Theme.textTertiary
        font.pixelSize: Metrics.fontBody
    }
}
