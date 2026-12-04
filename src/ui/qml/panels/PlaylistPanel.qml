import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Rectangle {
    id: panel
    property var mainWindow: null
    color: "transparent"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Metrics.space2
        spacing: Metrics.space2

        TabBar {
            Layout.fillWidth: true
            model: [
                { label: qsTr("Playlist"), glyph: "playlist" },
                { label: qsTr("Chapters"), glyph: "chapter" }
            ]
            currentIndex: 0
            id: tabs
        }

        SidebarList {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: tabs.currentIndex === 0
            model: Player.playlist
            currentIndex: {
                for (let i = 0; i < Player.playlist.length; ++i)
                    if (Player.playlist[i].current) return i
                return -1
            }
            onSelected: Player.playIndex(index)
            onRemoveRequested: Player.removeIndex(index)
            onReorder: function(from, to) {
                if (from !== to) Player.reorder ? Player.reorder(from, to) : Player.moveIndex(from, to)
            }
        }

        SidebarList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: tabs.currentIndex === 1
            model: panel.mainWindow ? panel.mainWindow.chapters : []
            currentIndex: 0
            onSelected: {
                const item = panel.mainWindow.chapters[index]
                if (item) Player.seek(item.time, true)
            }
            emptyText: qsTr("No chapters in this file")
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Metrics.sidebarFooterHeight
            spacing: Metrics.space1
            IconButton { glyph: "add"; label: qsTr("Add files"); onClicked: panel.mainWindow.fileDialog.open() }
            IconButton {
                glyph: "loop-file"
                label: qsTr("Loop off")
                checkable: true
                checked: false
                onToggled: label = checked ? qsTr("Loop file") : qsTr("Loop off")
            }
            IconButton { glyph: "shuffle"; label: qsTr("Shuffle"); checkable: true }
            Item { Layout.fillWidth: true }
            Text {
                text: qsTr("%1 items").arg(Player.playlist.length)
                color: Theme.textTertiary
                font.pixelSize: Metrics.fontCaption
            }
            IconButton { glyph: "trash"; label: qsTr("Clear playlist"); onClicked: Player.clearPlaylist ? Player.clearPlaylist() : {} }
        }
    }
}
