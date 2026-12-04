import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Controls.Popup {
    id: dialog
    property double duration: Player.duration
    signal jumpedTo(double seconds)

    width: 360
    height: 170
    modal: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    padding: 0
    anchors.centerIn: parent

    function parseTime(text) {
        const trimmed = text.trim().toLowerCase()
        if (trimmed.endsWith("%")) {
            const percent = Number(trimmed.slice(0, -1))
            if (!isFinite(percent) || percent < 0 || percent > 100) return NaN
            return duration * percent / 100
        }
        const parts = trimmed.split(":").map(Number)
        if (parts.some(Number.isNaN)) return NaN
        if (parts.length === 3) return parts[0] * 3600 + parts[1] * 60 + parts[2]
        if (parts.length === 2) return parts[0] * 60 + parts[1]
        return parts[0]
    }
    function jump() {
        const seconds = parseTime(timeField.text)
        if (!isFinite(seconds)) return
        dialog.jumpedTo(Math.max(0, Math.min(duration, seconds)))
        dialog.close()
    }

    contentItem: ColumnLayout {
        spacing: Metrics.space3
        SectionHeader { title: qsTr("Jump to") }
        Controls.TextField {
            id: timeField
            Layout.fillWidth: true
            placeholderText: qsTr("1:02:03, 62:03, 12 or 50%")
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontBody
            onAccepted: dialog.jump()
            Accessible.name: qsTr("Target time")
        }
        Text {
            visible: timeField.text.length > 0
            text: qsTr("Preview: %1").arg(isFinite(dialog.parseTime(timeField.text))
                                          ? Player.formatTime(dialog.parseTime(timeField.text))
                                          : qsTr("invalid"))
            color: isFinite(dialog.parseTime(timeField.text)) ? Theme.textSecondary : Theme.danger
            font.pixelSize: Metrics.fontCaption
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.space2
            PopUpButton {
                text: qsTr("Chapters")
                model: (typeof chapters !== "undefined" ? chapters : []).map(function(item) { return item.title })
            }
            Item { Layout.fillWidth: true }
            Controls.Button { text: qsTr("Cancel"); flat: true; onClicked: dialog.close() }
            Controls.Button { text: qsTr("Jump"); enabled: isFinite(dialog.parseTime(timeField.text)); onClicked: dialog.jump() }
        }
    }

    background: Rectangle {
        radius: Metrics.radiusPanel
        color: Theme.menuBg
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
}
