import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.ComboBox {
    id: picker
    property string label: qsTr("Font family")
    model: Qt.fontFamilies()
    implicitHeight: Metrics.hitMedium
    font.pixelSize: Metrics.fontBody

    Accessible.name: label
    displayText: currentText

    background: Rectangle {
        radius: Metrics.radiusControl
        color: picker.hovered ? Theme.bgControlHover : Theme.bgControl
        border.width: picker.activeFocus ? Metrics.focusRing : Metrics.hairline
        border.color: picker.activeFocus ? Theme.accent : Theme.stroke
    }
    popup: Controls.Popup {
        width: picker.width
        implicitHeight: Math.min(300, list.contentHeight)
        y: picker.height
        contentItem: ListView {
            id: list
            model: picker.model
            clip: true
            delegate: Controls.ItemDelegate {
                width: list.width
                text: modelData
                highlighted: picker.currentIndex === index
                onClicked: { picker.currentIndex = index; popup.close() }
                Accessible.name: text
            }
        }
        background: Rectangle {
            color: Theme.menuBg
            radius: Metrics.radiusControl
            border.width: Metrics.hairline
            border.color: Theme.stroke
        }
    }
}
