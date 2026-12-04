import QtQuick
import QtQuick.Controls as Controls
import "qrc:/qml/dialogs" as Dialogs

Controls.ApplicationWindow {
    width: 420
    height: 220
    visible: true
    color: Theme.bgWindowSecondary
    title: "Jump to preview"

    Dialogs.JumpToDialog {
        id: dialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        visible: true
        duration: 31
        onJumpedTo: function(seconds) { console.log("jump", seconds) }
    }
}
