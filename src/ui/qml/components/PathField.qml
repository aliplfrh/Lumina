import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import ".."

/* Shows a folder path with a Choose button; an empty path shows `placeholder`.
   The path itself is read-only so the value is always a real folder. */
Row {
    id: control
    property string path: ""
    property string placeholder: qsTr("Not set")
    property string dialogTitle: qsTr("Choose folder")
    property int fieldWidth: Metrics.settingsControlWidth - chooseButton.width - spacing
    signal picked(string path)

    spacing: Metrics.space2

    function displayPath(p) {
        if (!p)
            return ""
        return p.replace(/^file:\/\/\//, "").replace(/\//g, "\\")
    }

    Rectangle {
        width: control.fieldWidth
        height: Metrics.hitSmall
        radius: Metrics.radiusControl
        color: Theme.bgControl
        border.width: Metrics.hairline
        border.color: Theme.stroke

        Image {
            id: folderGlyph
            x: Metrics.space2
            anchors.verticalCenter: parent.verticalCenter
            source: "qrc:/icons/folder.svg"
            sourceSize: Qt.size(14, 14)
            width: 14
            height: 14
            opacity: 0.6
        }
        Text {
            anchors.left: folderGlyph.right
            anchors.right: parent.right
            anchors.leftMargin: Metrics.space1 + 2
            anchors.rightMargin: Metrics.space2
            anchors.verticalCenter: parent.verticalCenter
            text: control.path !== "" ? control.displayPath(control.path) : control.placeholder
            color: control.path !== "" ? Theme.textPrimary : Theme.textTertiary
            font.pixelSize: Metrics.fontSmall
            elide: Text.ElideMiddle
        }
        Controls.ToolTip.visible: hover.hovered && control.path !== ""
        Controls.ToolTip.text: control.displayPath(control.path)
        HoverHandler { id: hover }
    }

    PushButton {
        id: chooseButton
        text: qsTr("Choose…")
        onClicked: folderDialog.open()
    }

    FolderDialog {
        id: folderDialog
        title: control.dialogTitle
        currentFolder: control.path !== "" ? control.path : ""
        onAccepted: control.picked(selectedFolder.toString())
    }
}
