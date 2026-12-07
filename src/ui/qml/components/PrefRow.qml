import QtQuick
import QtQuick.Layouts
import ".."

/* One preference: label and optional caption on the left, the control on the
   right. Rows live inside a PrefSection card, which draws the dividers.

   `keywords` feeds settings search together with the label and caption, so a
   row can be found by words that are not on screen ("hwdec", "gpu"). */
Item {
    id: row
    property string label: ""
    property string caption: ""
    property string keywords: ""
    property bool showDivider: false
    property bool highlighted: false
    /* Use `available` instead of `visible` to hide a row conditionally, so the
       search filter can still combine with it. */
    property bool available: true
    property string filter: ""
    /* Controls that need the full row width (chip lists, previews) go in
       `below`; they render under the label instead of beside it. */
    default property alias content: controlSlot.data
    property alias below: belowSlot.data
    property bool belowVisible: belowSlot.children.length > 0

    readonly property string searchText:
        (label + " " + caption + " " + keywords).toLowerCase()
    readonly property bool matches: filter === "" || searchText.indexOf(filter) >= 0
    readonly property bool shown: available && matches

    visible: shown
    Layout.fillWidth: true
    implicitHeight: Math.max(Metrics.settingsRowMinHeight,
                             body.implicitHeight + Metrics.space3 * 2)

    Accessible.role: Accessible.Grouping
    Accessible.name: label

    Rectangle {
        anchors.fill: parent
        color: Theme.accent
        opacity: row.highlighted ? 0.14 : 0
        Behavior on opacity { NumberAnimation { duration: Metrics.fadeOutMs } }
    }

    Rectangle {
        visible: row.showDivider
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Metrics.settingsRowPadding
        height: Metrics.hairline
        color: Theme.separator
    }

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Metrics.settingsRowPadding
        anchors.rightMargin: Metrics.settingsRowPadding
        spacing: Metrics.space3

        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.space4

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: row.label
                    color: Theme.textPrimary
                    font.pixelSize: Metrics.fontBody
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    visible: row.caption !== ""
                    text: row.caption
                    color: Theme.textTertiary
                    font.pixelSize: Metrics.fontSmall
                    wrapMode: Text.Wrap
                    lineHeight: 1.15
                }
            }

            Row {
                id: controlSlot
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                spacing: Metrics.space2
            }
        }

        Column {
            id: belowSlot
            Layout.fillWidth: true
            visible: row.belowVisible && children.length > 0
            spacing: Metrics.space2
        }
    }
}
