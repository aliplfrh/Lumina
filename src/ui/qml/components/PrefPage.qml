import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

/* Scrollable settings page: large title, PrefSections, optional footer.
   `filter` is pushed to every section so search can narrow the page. */
Controls.ScrollView {
    id: page
    property string title: ""
    property string subtitle: ""
    property string filter: ""
    default property alias sections: column.data
    readonly property alias contentColumn: column

    /* Number of rows matching the filter, for the sidebar badge. */
    function matchCount() {
        let n = 0
        const visit = function(item) {
            for (let i = 0; i < item.children.length; ++i) {
                const child = item.children[i]
                if (child.searchText !== undefined) {
                    if (child.available && child.matches)
                        ++n
                } else {
                    visit(child)
                }
            }
        }
        visit(column)
        return n
    }

    contentWidth: availableWidth
    clip: true
    Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

    ColumnLayout {
        id: header
        x: Metrics.settingsPagePadding
        y: Metrics.space6
        width: page.availableWidth - Metrics.settingsPagePadding * 2
        spacing: Metrics.space1
        Text {
            text: page.title
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontPageTitle
            font.weight: Font.DemiBold
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Text {
            Layout.fillWidth: true
            visible: page.subtitle !== ""
            text: page.subtitle
            color: Theme.textTertiary
            font.pixelSize: Metrics.fontSmall
            wrapMode: Text.Wrap
        }
    }

    ColumnLayout {
        id: column
        x: Metrics.settingsPagePadding
        y: header.y + header.implicitHeight + Metrics.space6
        width: page.availableWidth - Metrics.settingsPagePadding * 2
        spacing: Metrics.space6
        onChildrenChanged: page.pushFilter()
    }

    // Spacer so the last section is not flush with the window edge.
    Item {
        y: column.y + column.implicitHeight
        width: 1
        height: Metrics.settingsPagePadding
    }
    contentHeight: column.y + column.implicitHeight + Metrics.settingsPagePadding

    function pushFilter() {
        for (let i = 0; i < column.children.length; ++i) {
            const child = column.children[i]
            if (child.filter !== undefined)
                child.filter = page.filter
        }
    }
    onFilterChanged: pushFilter()
}
