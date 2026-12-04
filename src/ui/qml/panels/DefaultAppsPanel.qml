import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

/* Settings > Default apps.

   Windows will not let an app silently take over a file type the user has
   already chosen, so the pane does the honest thing: it registers everything
   Lumina is allowed to register, shows exactly which types still belong to
   another app, and opens the one Windows page where the user can finish. */
Rectangle {
    id: pane
    property var mainWindow: null
    color: "transparent"
    implicitHeight: paneLayout.implicitHeight

    readonly property int supportedCount: typeof FileTypes !== "undefined"
        ? FileTypes.extensionCount() : 0
    readonly property int pendingCount: typeof FileTypes !== "undefined"
        ? FileTypes.pendingExtensionCount() : 0
    readonly property bool registered: typeof FileTypes !== "undefined"
        ? FileTypes.isRegistered() : false
    readonly property var pendingList: typeof FileTypes !== "undefined"
        ? FileTypes.pendingExtensions() : []

    ColumnLayout {
        id: paneLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Metrics.space2

        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.space3

            Image {
                source: "qrc:/branding/lumina.png"
                sourceSize: Qt.size(56, 56)
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                smooth: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: typeof AppInfo !== "undefined"
                          ? AppInfo.displayName + " " + AppInfo.version : qsTr("Lumina")
                    color: Theme.textPrimary
                    font.pixelSize: Metrics.fontBody
                    font.weight: Font.DemiBold
                }
                Text {
                    text: pane.registered
                          ? qsTr("Registered for %1 file types").arg(pane.supportedCount)
                          : qsTr("Not registered yet")
                    color: Theme.textSecondary
                    font.pixelSize: Metrics.fontSmall
                }
            }

            Controls.Button {
                text: qsTr("Set defaults in Windows")
                enabled: typeof FileTypes !== "undefined"
                palette.buttonText: Theme.textPrimary
                palette.button: Theme.bgControlPressed
                onClicked: FileTypes.openDefaultAppsPage()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: body.implicitHeight + Metrics.space3 * 2
            radius: Metrics.radiusPanel
            color: pane.pendingCount > 0 ? "#2A2318" : "#18251B"
            border.width: Metrics.hairline
            border.color: pane.pendingCount > 0 ? "#5A4520" : "#25402B"

            ColumnLayout {
                id: body
                anchors.fill: parent
                anchors.margins: Metrics.space3
                spacing: Metrics.space1
                Text {
                    text: pane.pendingCount > 0
                          ? qsTr("%1 file types still open with another app").arg(pane.pendingCount)
                          : qsTr("Lumina is the default for every supported type")
                    color: Theme.textPrimary
                    font.pixelSize: Metrics.fontBody
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    visible: pane.pendingCount > 0
                    text: qsTr("Windows protects an existing choice. Use the button above, or right-click a file and choose Open with > Lumina > Always.")
                          + "\n\n" + pane.pendingList.join("  ")
                    color: Theme.textSecondary
                    font.pixelSize: Metrics.fontSmall
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    visible: pane.pendingCount === 0
                    text: qsTr("Double-clicking any listed file type starts playback in Lumina.")
                    color: Theme.textSecondary
                    font.pixelSize: Metrics.fontSmall
                }
            }
        }

        Text {
            text: qsTr("Supported file types")
            color: Theme.textSecondary
            font.pixelSize: Metrics.fontSection
            font.weight: Font.DemiBold
            font.letterSpacing: Metrics.sectionLetterSpacing
            Layout.topMargin: Metrics.space2
        }

        Flow {
            id: chips
            Layout.fillWidth: true
            Layout.preferredHeight: childrenRect.height
            height: childrenRect.height
            spacing: Metrics.space2
            Repeater {
                model: typeof FileTypes !== "undefined" ? FileTypes.extensionsList() : []
                delegate: Rectangle {
                    required property string modelData
                    width: chipText.implicitWidth + Metrics.space3 * 2
                    height: 24
                    radius: Metrics.radiusChip
                    color: pane.pendingList.indexOf(modelData) >= 0 ? "#332C1C" : Theme.bgControl
                    border.width: Metrics.hairline
                    border.color: pane.pendingList.indexOf(modelData) >= 0 ? "#5C4A22" : Theme.stroke
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: modelData
                        color: Theme.textPrimary
                        font.pixelSize: Metrics.fontSmall
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}