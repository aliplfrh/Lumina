import QtQuick
import QtQuick.Controls

Menu {
    id: menu
    padding: 6
    implicitWidth: 230
    palette.text: Theme.text
    palette.windowText: Theme.text
    palette.buttonText: Theme.text
    palette.highlight: "#424246"
    palette.highlightedText: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: 12
    background: Rectangle {
        color: Theme.menuBg
        radius: 8
        border.color: "#35FFFFFF"
        border.width: 1
    }
}
