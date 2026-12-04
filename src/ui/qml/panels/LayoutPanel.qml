import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

Rectangle {
    id: panel
    property var mainWindow: null
    color: "transparent"

    Flickable {
        anchors.fill: parent
        anchors.margins: Metrics.space2
        contentHeight: content.implicitHeight
        clip: true
        ColumnLayout {
            id: content
            width: parent.width
            spacing: Metrics.space2

            SectionHeader { title: qsTr("Window") }
            FormRow {
                label: qsTr("Lock aspect ratio")
                caption: qsTr("Keep the video aspect while resizing")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.lockAspect : true
                    onToggled: if (mainWindow) mainWindow.lockAspect = checked
                }
            }
            FormRow {
                label: qsTr("Always on top")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.stayOnTop : false
                    onToggled: if (mainWindow) mainWindow.stayOnTop = checked
                }
            }
            SectionHeader { title: qsTr("Appearance") }
            FormRow {
                label: qsTr("Edge-to-edge video")
                caption: qsTr("Video extends under the sidebars")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.edgeToEdge : true
                    onToggled: if (mainWindow) mainWindow.edgeToEdge = checked
                }
            }
            FormRow {
                label: qsTr("Dock title bar")
                caption: qsTr("Keep the title bar visible above the video")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.dockTitleBar : false
                    onToggled: if (mainWindow) mainWindow.dockTitleBar = checked
                }
            }
            FormRow {
                label: qsTr("Dock sidebars")
                Switch { text: ""; checked: false }
            }
            FormRow {
                label: qsTr("Dock OSC")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.dockOSC : false
                    onToggled: if (mainWindow) mainWindow.dockOSC = checked
                }
            }
            FormRow {
                label: qsTr("Blur background")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.blurEnabled : true
                    onToggled: if (mainWindow) mainWindow.blurEnabled = checked
                }
            }
            FormRow {
                label: qsTr("Reduce effects")
                caption: qsTr("Replace blur with flat panels and disable animation")
                Switch {
                    text: ""
                    checked: mainWindow ? mainWindow.reduceEffects : false
                    onToggled: if (mainWindow) mainWindow.reduceEffects = checked
                }
            }
            SectionHeader { title: qsTr("Controller") }
            FormRow {
                label: qsTr("OSC position")
                SegmentedControl {
                    width: 180
                    model: [qsTr("Top"), qsTr("Bottom")]
                    currentIndex: mainWindow && mainWindow.oscPosition === "top" ? 0 : 1
                    onActivated: if (mainWindow) mainWindow.oscPosition = index === 0 ? "top" : "bottom"
                }
            }
        }
    }
}
