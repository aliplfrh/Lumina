import QtQuick
import QtQuick.Controls as Controls
import QtQml.Models
import ".."

/* Pop-up menu button.

   `model` is either a list of strings (legacy: the caller sets `text` and
   handles `selected(index)`) or a list of {value, label} objects. With objects,
   bind `currentValue`; the button shows the matching label, ticks it in the
   menu and emits `activated(value)` when the user picks something else. */
Controls.Button {
    id: control
    property var model: []
    property var currentValue: undefined
    property string label: text
    property string glyph: "chevron-down"
    signal selected(int index)
    signal activated(var value)

    function entryLabel(entry) {
        return typeof entry === "string" ? entry : (entry.label || String(entry.value))
    }
    function entryValue(entry) {
        return typeof entry === "string" ? entry : entry.value
    }
    readonly property int currentIndex: {
        for (let i = 0; i < model.length; ++i)
            if (entryValue(model[i]) === currentValue)
                return i
        return -1
    }

    text: currentIndex >= 0 ? entryLabel(model[currentIndex]) : ""
    implicitHeight: Metrics.hitSmall
    leftPadding: Metrics.space3
    rightPadding: Metrics.space2
    font.pixelSize: Metrics.fontBody
    focusPolicy: Qt.StrongFocus

    Accessible.name: label
    Accessible.role: Accessible.ComboBox

    contentItem: Item {
        implicitWidth: valueText.implicitWidth + Metrics.space2 + Metrics.iconSize
        implicitHeight: valueText.implicitHeight
        Text {
            id: valueText
            anchors.left: parent.left
            anchors.right: chevron.left
            anchors.rightMargin: Metrics.space2
            anchors.verticalCenter: parent.verticalCenter
            text: control.text
            color: Theme.textPrimary
            font: control.font
            elide: Text.ElideRight
        }
        Image {
            id: chevron
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            source: "qrc:/icons/" + control.glyph + ".svg"
            sourceSize: Qt.size(Metrics.iconSize, Metrics.iconSize)
            width: Metrics.iconSize
            height: Metrics.iconSize
            opacity: 0.6
        }
    }
    background: Rectangle {
        radius: Metrics.radiusControl
        color: control.down ? Theme.bgControlPressed
             : control.hovered ? Theme.bgControlHover : Theme.bgControl
        border.width: control.visualFocus ? Metrics.focusRing : Metrics.hairline
        border.color: control.visualFocus ? Theme.accent : Theme.stroke
    }
    onClicked: controlMenu.popup(control, 0, control.height + Metrics.space1)

    Controls.Menu {
        id: controlMenu
        width: Math.max(control.width, implicitWidth)
        palette.text: Theme.textPrimary
        palette.windowText: Theme.textPrimary
        palette.buttonText: Theme.textPrimary
        palette.highlight: Theme.highlight
        palette.highlightedText: "#FFFFFF"
        background: Rectangle {
            implicitWidth: 160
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
                text: control.entryLabel(modelData)
                checkable: control.currentValue !== undefined
                checked: index === control.currentIndex
                font.pixelSize: Metrics.fontBody
                onTriggered: {
                    control.selected(index)
                    if (control.entryValue(modelData) !== control.currentValue)
                        control.activated(control.entryValue(modelData))
                }
            }
            onObjectAdded: function(index, object) { controlMenu.insertItem(index, object) }
            onObjectRemoved: function(index, object) { controlMenu.removeItem(object) }
        }
    }
}
