import QtQuick
import ".."
import "../components"

Rectangle {
    color: "transparent"
    EmptyState {
        anchors.centerIn: parent
        glyph: "plugin"
        title: qsTr("Plugins are coming in a future version")
        message: qsTr("The panel is reserved for the v2 plugin system.")
    }
}
