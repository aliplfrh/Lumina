import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

Controls.Popup {
    id: toast
    property string message: ""
    property string actionText: ""
    signal actionTriggered()

    padding: Metrics.space2
    implicitWidth: Math.min(420, row.implicitWidth + Metrics.space6)
    implicitHeight: Metrics.hitLarge
    y: 0

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Metrics.toastInMs }
        NumberAnimation { property: "y"; from: Metrics.space2; to: 0; duration: Metrics.toastInMs }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Metrics.toastOutMs }
    }

    contentItem: RowLayout {
        id: row
        spacing: Metrics.space3
        Text {
            text: toast.message
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontBody
            elide: Text.ElideRight
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
        }
        Controls.Button {
            visible: toast.actionText !== ""
            text: toast.actionText
            flat: true
            font.pixelSize: Metrics.fontSmall
            onClicked: toast.actionTriggered()
            Accessible.name: text
        }
    }
    background: Rectangle {
        radius: Metrics.radiusChip
        color: Qt.rgba(Theme.menuBg.r, Theme.menuBg.g, Theme.menuBg.b, 0.94)
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
}
