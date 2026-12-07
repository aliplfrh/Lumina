import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

/* Settings navigation: search on top, then one row per page with a glyph.
   While a search is active, pages without a match are dimmed and show no
   count; pages with matches show how many rows matched. */
ColumnLayout {
    id: sidebar
    property var pages: []          // [{ title, glyph }]
    property int currentIndex: 0
    property var matchCounts: []    // parallel to pages; empty when not searching
    property alias searchText: search.text
    signal activated(int index)

    function focusSearch() {
        search.forceActiveFocus()
        search.selectAll()
    }

    spacing: Metrics.space3

    SearchField {
        id: search
        Layout.fillWidth: true
        Layout.preferredHeight: Metrics.hitSmall
        label: qsTr("Search")
        Keys.onDownPressed: list.forceActiveFocus()
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        model: sidebar.pages
        spacing: 2
        clip: true
        currentIndex: sidebar.currentIndex
        keyNavigationEnabled: true
        boundsBehavior: Flickable.StopAtBounds
        Accessible.role: Accessible.List
        Accessible.name: qsTr("Settings pages")

        Keys.onUpPressed: { if (currentIndex > 0) sidebar.activated(currentIndex - 1) }
        Keys.onDownPressed: { if (currentIndex < count - 1) sidebar.activated(currentIndex + 1) }

        delegate: Controls.ItemDelegate {
            id: item
            required property int index
            required property var modelData
            readonly property bool current: index === sidebar.currentIndex
            readonly property bool searching: sidebar.matchCounts.length > 0
            readonly property int matches: searching ? sidebar.matchCounts[index] || 0 : 0

            width: list.width
            height: Metrics.settingsSidebarRow
            padding: 0
            leftPadding: Metrics.space2
            rightPadding: Metrics.space2
            focusPolicy: Qt.NoFocus
            opacity: searching && matches === 0 ? 0.4 : 1
            text: modelData.title
            Accessible.role: Accessible.ListItem
            Accessible.name: modelData.title
            Accessible.selected: current
            onClicked: sidebar.activated(index)

            contentItem: RowLayout {
                spacing: Metrics.space2
                Image {
                    Layout.preferredWidth: Metrics.iconSize
                    Layout.preferredHeight: Metrics.iconSize
                    source: "qrc:/icons/" + item.modelData.glyph + ".svg"
                    sourceSize: Qt.size(Metrics.iconSize, Metrics.iconSize)
                    opacity: item.current ? 1 : 0.75
                }
                Text {
                    Layout.fillWidth: true
                    text: item.text
                    color: item.current ? "#FFFFFF" : Theme.textSecondary
                    font.pixelSize: Metrics.fontBody
                    font.weight: item.current ? Font.Medium : Font.Normal
                    elide: Text.ElideRight
                }
                Text {
                    visible: item.searching && item.matches > 0
                    text: item.matches
                    color: item.current ? "#FFFFFF" : Theme.textTertiary
                    font.pixelSize: Metrics.fontCaption
                    font.features: { "tnum": 1 }
                }
            }
            background: Rectangle {
                radius: Metrics.radiusControl
                color: item.current ? Theme.accent
                     : item.hovered ? Theme.bgControlHover : "transparent"
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: typeof AppInfo !== "undefined"
        text: typeof AppInfo !== "undefined" ? AppInfo.displayName + " " + AppInfo.version : ""
        color: Theme.textTertiary
        font.pixelSize: Metrics.fontCaption
        horizontalAlignment: Text.AlignHCenter
    }
}
