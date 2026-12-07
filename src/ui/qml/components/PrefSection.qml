import QtQuick
import QtQuick.Layouts
import ".."

/* A titled group of PrefRows on a rounded card, IINA-style sections with the
   Lumina palette. The section hides itself when search leaves no rows. */
ColumnLayout {
    id: section
    property string title: ""
    property string footnote: ""
    property string filter: ""
    default property alias rows: card.rows

    readonly property bool hasVisibleRows: card.visibleCount > 0

    Layout.fillWidth: true
    spacing: Metrics.space2
    visible: hasVisibleRows

    Text {
        visible: section.title !== ""
        Layout.leftMargin: Metrics.space1
        text: section.title
        color: Theme.textSecondary
        font.pixelSize: Metrics.fontBody
        font.weight: Font.DemiBold
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    Rectangle {
        id: card
        property alias rows: column.data
        property int visibleCount: 0

        Layout.fillWidth: true
        implicitHeight: column.implicitHeight
        radius: Metrics.settingsCardRadius
        color: Theme.bgCard
        border.width: Metrics.hairline
        border.color: Theme.stroke
        clip: true

        function refresh() {
            let first = true
            let count = 0
            for (let i = 0; i < column.children.length; ++i) {
                const child = column.children[i]
                if (child.filter !== undefined)
                    child.filter = section.filter
                // Count by the row's own state: `visible` also turns false when
                // the whole section is hidden, which would never recover.
                const shown = child.shown !== undefined ? child.shown : child.visible
                if (!shown)
                    continue
                if (child.showDivider !== undefined)
                    child.showDivider = !first
                first = false
                ++count
            }
            visibleCount = count
        }

        ColumnLayout {
            id: column
            width: parent.width
            spacing: 0
            onChildrenChanged: Qt.callLater(card.refresh)
        }

        Repeater {
            // Re-run the divider pass whenever a row is shown or hidden.
            model: column.children
            delegate: Item {
                required property var modelData
                Connections {
                    target: modelData
                    ignoreUnknownSignals: true
                    function onShownChanged() { Qt.callLater(card.refresh) }
                }
            }
        }

        Component.onCompleted: refresh()
        Connections {
            target: section
            function onFilterChanged() { card.refresh() }
        }
    }

    Text {
        visible: section.footnote !== ""
        Layout.fillWidth: true
        Layout.leftMargin: Metrics.space1
        Layout.rightMargin: Metrics.space1
        text: section.footnote
        color: Theme.textTertiary
        font.pixelSize: Metrics.fontSmall
        wrapMode: Text.Wrap
    }
}
