import QtQuick
import QtQuick.Controls as Controls
import "qrc:/qml/panels" as Panels

Controls.ApplicationWindow {
    width: 700
    height: 560
    visible: true
    color: "#1E1E1E"
    Panels.DefaultAppsPanel {
        anchors.fill: parent
        anchors.margins: 16
    }
}
