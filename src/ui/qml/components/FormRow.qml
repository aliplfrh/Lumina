import QtQuick
import QtQuick.Layouts
import ".."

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
        Layout.fillHeight: true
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
        Layout.fillWidth: true
        Layout.minimumWidth: 120
    }
}
