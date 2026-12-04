import QtQuick
import QtQuick.Controls as Controls
import QtQml.Models
import ".."

Controls.Button {
    id: control
    property var model: []
    property string label: text
    property string glyph: "chevron-down"
    signal selected(int index)

    implicitHeight: Metrics.hitMedium
    leftPadding: Metrics.space2
    rightPadding: Metrics.space6
    font.pixelSize: Metrics.fontBody

    Accessible.name: label

    contentItem: Row {
        spacing: Metrics.space2
        Text {
            text: control.text
            color: Theme.textPrimary
            font: control.font
            anchors.verticalCenter: parent.verticalCenter
        }
        Image {
            anchors.verticalCenter: parent.verticalCenter
            source: "qrc:/icons/" + control.glyph + ".svg"
            sourceSize: Qt.size(Metrics.iconSize, Metrics.iconSize)
            width: Metrics.iconSize
            height: Metrics.iconSize
            opacity: 0.7
        }
    }
    background: Rectangle {
        radius: Metrics.radiusControl
        color: control.down ? Theme.bgControlPressed
             : control.hovered ? Theme.bgControlHover : Theme.bgControl
        border.width: Metrics.hairline
        border.color: Theme.stroke
    }
    onClicked: controlMenu.open()

    Controls.Menu {
        id: controlMenu
        palette.text: Theme.textPrimary
        palette.windowText: Theme.textPrimary
        palette.buttonText: Theme.textPrimary
        palette.highlight: Theme.highlight
        background: Rectangle {
            color: Theme.menuBg
            radius: Metrics.radiusPanel
            border.width: Metrics.hairline
            border.color: Theme.stroke
        }
        Instantiator {
            model: control.model
            delegate: Controls.MenuItem {
                required property var modelData
                required property int index
                text: modelData
                onTriggered: control.selected(index)
            }
            onObjectAdded: function(index, object) { controlMenu.insertItem(index, object) }
            onObjectRemoved: function(index, object) { controlMenu.removeItem(object) }
        }
    }
}
