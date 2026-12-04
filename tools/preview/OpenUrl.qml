import QtQuick
import QtQuick.Controls as Controls
import "qrc:/qml/dialogs" as Dialogs

Controls.ApplicationWindow {
    width: 480
    height: 240
    visible: true
    color: Theme.bgWindowSecondary
    title: "Open URL preview"

    Dialogs.OpenUrlDialog {
        id: dialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        visible: true
        onOpenedUrl: function(url) { console.log("open url", url) }
    }
}
