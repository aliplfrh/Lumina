import QtQuick
import QtQuick.Layouts
import ".."

/* Label (+ optional caption) on the left, a control on the right.

   The control slot must report a height, otherwise a bare control (a Switch, a
   SegmentedControl) collapses the row to the label's height and overflows. */
RowLayout {
    id: row
    property string label: ""
    property string caption: ""
    property alias control: controlSlot.control
    default property alias content: controlSlot.data

    Layout.fillWidth: true
    spacing: Metrics.space3

    ColumnLayout {
        Layout.preferredWidth: 130
        Layout.alignment: Qt.AlignTop
        spacing: Metrics.space1 / 2
        Text {
            text: row.label
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontBody
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Text {
            visible: row.caption !== ""
            text: row.caption
            color: Theme.textTertiary
            font.pixelSize: Metrics.fontCaption
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }

    Item {
        id: controlSlot
        property Item control: null
        implicitHeight: {
            let tallest = Metrics.controlHeight
            for (let i = 0; i < children.length; ++i) {
                const child = children[i]
                if (!child.visible)
                    continue
                tallest = Math.max(tallest, child.implicitHeight || child.height)
            }
            return tallest
        }
        Layout.fillWidth: true
        Layout.minimumWidth: 120
        Layout.alignment: Qt.AlignTop

        // Bare controls sit at the top-left of the slot by default; anchoring
        // them vertically keeps a switch or slider where the design expects it.
        onChildrenChanged: {
            for (let i = 0; i < children.length; ++i) {
                const child = children[i]
                if (!child.anchors.top && !child.anchors.verticalCenter && !child.anchors.fill)
                    child.anchors.verticalCenter = verticalCenter
            }
        }
    }
}