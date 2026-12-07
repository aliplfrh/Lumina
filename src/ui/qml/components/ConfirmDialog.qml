import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

/* Modal yes/no for destructive actions. The confirm button carries the verb
   ("Restore", "Clear") so the choice is readable without the message. */
Controls.Popup {
    id: dialog
    property string titleText: ""
    property string message: ""
    property string confirmText: qsTr("OK")
    property bool destructive: true
    signal confirmed()

    modal: true
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    padding: Metrics.space6
    width: Math.min(400, parent ? parent.width - Metrics.space8 * 2 : 400)
    anchors.centerIn: Controls.Overlay.overlay

    Controls.Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.45) }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Metrics.fadeInMs } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Metrics.fadeInMs } }

    contentItem: ColumnLayout {
        spacing: Metrics.space2
        Text {
            Layout.fillWidth: true
            text: dialog.titleText
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontTitle + 1
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
        }
        Text {
            Layout.fillWidth: true
            text: dialog.message
            color: Theme.textSecondary
            font.pixelSize: Metrics.fontBody
            wrapMode: Text.Wrap
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Metrics.space4
            spacing: Metrics.space2
            Item { Layout.fillWidth: true }
            PushButton {
                text: qsTr("Cancel")
                onClicked: dialog.close()
            }
            PushButton {
                id: confirmButton
                tone: dialog.destructive ? "danger" : "accent"
                text: dialog.confirmText
                onClicked: { dialog.confirmed(); dialog.close() }
            }
        }
    }
    onOpened: confirmButton.forceActiveFocus()

    background: Rectangle {
        radius: Metrics.radiusPanel
        color: Theme.menuBg
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
}
