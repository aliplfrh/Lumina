import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Controls.ApplicationWindow {
    id: window
    width: Metrics.historyWidth
    height: Metrics.historyHeight
    minimumWidth: 520
    minimumHeight: 320
    visible: false
    color: Theme.bgWindowSecondary
    title: qsTr("Playback history")
    font.family: Metrics.fontFamily
    palette.window: Theme.bgWindowSecondary
    palette.windowText: Theme.textPrimary
    palette.text: Theme.textPrimary
    palette.buttonText: Theme.textPrimary
    palette.highlight: Theme.accent

    property var entries: []
    property string filter: ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Metrics.space4
        spacing: Metrics.space3

        RowLayout {
            Layout.fillWidth: true
            SearchField {
                Layout.fillWidth: true
                label: qsTr("Search history")
                onTextChanged: window.filter = text.toLowerCase()
            }
            SegmentedControl {
                model: [qsTr("Today"), qsTr("This week"), qsTr("Earlier"), qsTr("All")]
                currentIndex: 3
            }
            IconButton { glyph: "trash"; label: qsTr("Clear all") }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: window.entries.filter(function(entry) {
                return !window.filter || (entry.title + " " + entry.path).toLowerCase().indexOf(window.filter) >= 0
            })
            spacing: Metrics.space1
            delegate: Controls.ItemDelegate {
                required property var modelData
                required property int index
                width: parent.width
                height: Metrics.welcomeRow
                onClicked: console.log("play", modelData.path)
                Accessible.name: modelData.title
                Accessible.role: Accessible.ListItem
                background: Rectangle {
                    radius: Metrics.radiusControl
                    color: parent.hovered ? Theme.bgControlHover : "transparent"
                }
                contentItem: RowLayout {
                    spacing: Metrics.space3
                    FileIcon {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        iconSize: 32
                        fileName: modelData.path
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: modelData.title
                            color: Theme.textPrimary
                            font.pixelSize: Metrics.fontBody
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            height: Metrics.sliderTrack
                            radius: 1
                            color: Theme.track
                            Rectangle {
                                width: (modelData.resumePercent / 100) * parent.width
                                height: parent.height
                                radius: parent.radius
                                color: Theme.accent
                            }
                        }
                    }
                    Text {
                        text: modelData.lastPlayed
                        color: Theme.textTertiary
                        font.pixelSize: Metrics.fontCaption
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: qsTr("%1 items").arg(window.entries.length)
            color: Theme.textTertiary
            font.pixelSize: Metrics.fontCaption
        }
    }
}
