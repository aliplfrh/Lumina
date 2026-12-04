import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

Controls.Popup {
    id: dialog
    property string titleText: ""
    property string message: ""
    property string detailText: ""
    property bool canRetry: false
    property bool canOpenLog: false
    property alias showDetails: details.visible
    signal accepted()
    signal retried()
    signal logRequested()

    modal: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(460, parent ? parent.width - Metrics.space6 : 460)
    anchors.centerIn: parent

    enter: Transition { NumberAnimation { property: "opacity"; duration: Metrics.fadeInMs } }
    exit: Transition { NumberAnimation { property: "opacity"; duration: Metrics.fadeOutMs } }

    contentItem: ColumnLayout {
        spacing: Metrics.space3
        Text {
            text: dialog.titleText
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontTitle
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        Text {
            text: dialog.message
            color: Theme.textSecondary
            font.pixelSize: Metrics.fontBody
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Controls.Button {
            text: dialog.showDetails ? qsTr("Hide details") : qsTr("Details")
            flat: true
            visible: dialog.detailText !== ""
            onClicked: dialog.showDetails = !dialog.showDetails
            Accessible.name: text
        }
        Rectangle {
            id: details
            visible: false
            Layout.fillWidth: true
            Layout.preferredHeight: detailTextArea.implicitHeight + Metrics.space4
            radius: Metrics.radiusControl
            color: Theme.bgControl
            border.width: Metrics.hairline
            border.color: Theme.stroke
            Flickable {
                anchors.fill: parent
                anchors.margins: Metrics.space2
                clip: true
                contentHeight: detailTextArea.implicitHeight
                Text {
                    id: detailTextArea
                    width: parent.width
                    text: dialog.detailText
                    color: Theme.textTertiary
                    font.family: Metrics.fontMono
                    font.pixelSize: Metrics.fontCaption
                    wrapMode: Text.Wrap
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.space2
            Item { Layout.fillWidth: true }
            Controls.Button {
                visible: dialog.canOpenLog
                text: qsTr("Open log")
                onClicked: dialog.logRequested()
            }
            Controls.Button {
                visible: dialog.canRetry
                text: qsTr("Retry")
                onClicked: { dialog.retried(); dialog.close() }
            }
            Controls.Button {
                text: qsTr("Close")
                onClicked: { dialog.accepted(); dialog.close() }
            }
        }
    }
    background: Rectangle {
        radius: Metrics.radiusPanel
        color: Theme.menuBg
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
}
