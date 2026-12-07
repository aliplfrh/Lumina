import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Controls.Popup {
    id: dialog
    signal openedUrl(string url)

    width: Metrics.openUrlWidth
    height: credentials.visible ? 260 : 200
    modal: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    padding: Metrics.space4
    anchors.centerIn: parent

    contentItem: ColumnLayout {
        spacing: Metrics.space3
        SectionHeader { title: qsTr("Open URL") }
        Controls.TextField {
            id: urlField
            Layout.fillWidth: true
            placeholderText: qsTr("https://example.com/video")
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontBody
            background: Rectangle {
                radius: Metrics.radiusControl
                color: Theme.bgControl
                border.width: urlField.activeFocus ? Metrics.focusRing : Metrics.hairline
                border.color: urlField.activeFocus ? Theme.accent : Theme.stroke
            }
            onAccepted: dialog.openIfValid()
            Accessible.name: qsTr("Media URL")
        }
        Controls.CheckBox {
            id: showCredentials
            text: qsTr("Use a username and password")
            font.pixelSize: Metrics.fontSmall
        }
        RowLayout {
            id: credentials
            visible: showCredentials.checked
            spacing: Metrics.space2
            Controls.TextField {
                Layout.fillWidth: true
                placeholderText: qsTr("Username")
                echoMode: TextInput.Normal
                color: Theme.textPrimary
                font.pixelSize: Metrics.fontSmall
                background: Rectangle { radius: Metrics.radiusControl; color: Theme.bgControl; border.width: Metrics.hairline; border.color: Theme.stroke }
            }
            Controls.TextField {
                Layout.fillWidth: true
                placeholderText: qsTr("Password")
                echoMode: TextInput.Password
                color: Theme.textPrimary
                font.pixelSize: Metrics.fontSmall
                background: Rectangle { radius: Metrics.radiusControl; color: Theme.bgControl; border.width: Metrics.hairline; border.color: Theme.stroke }
            }
        }
        Text {
            id: validation
            visible: urlField.text.length > 0 && !validUrl(urlField.text)
            text: qsTr("Enter a full http(s) or rtsp URL.")
            color: Theme.danger
            font.pixelSize: Metrics.fontCaption
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.space2
            Item { Layout.fillWidth: true }
            Controls.Button { text: qsTr("Cancel"); flat: true; onClicked: dialog.close() }
            Controls.Button {
                text: qsTr("Open")
                enabled: validUrl(urlField.text)
                onClicked: dialog.openIfValid()
            }
        }
    }

    function validUrl(url) {
        return /^(https?:\/\/|rtsp:\/\/|rtmp:\/\/)/i.test(url.trim())
    }
    function openIfValid() {
        if (!validUrl(urlField.text)) return
        dialog.openedUrl(urlField.text.trim())
        dialog.close()
    }

    background: Rectangle {
        radius: Metrics.radiusPanel
        color: Theme.menuBg
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
}
