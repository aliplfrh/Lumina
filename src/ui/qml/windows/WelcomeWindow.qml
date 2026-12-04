import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Controls.ApplicationWindow {
    id: window
    width: Metrics.welcomeWidth
    height: Metrics.welcomeHeight
    minimumWidth: width
    minimumHeight: height
    maximumWidth: width
    maximumHeight: height
    visible: false
    flags: Qt.Window | Qt.FramelessWindowHint
    color: Theme.bgWindowSecondary
    title: qsTr("Welcome to Lumina")
    font.family: Metrics.fontFamily
    palette.window: Theme.bgWindowSecondary
    palette.windowText: Theme.textPrimary
    palette.text: Theme.textPrimary
    palette.buttonText: Theme.textPrimary
    palette.highlight: Theme.accent

    property var recentFiles: []
    signal openRequested(string path)

    Rectangle {
        id: titleBar
        width: parent.width
        height: Metrics.titleBarHeight
        color: Theme.bgTitleBar
        radius: Metrics.radiusWindow
        MouseArea { anchors.fill: parent; onPressed: window.startSystemMove() }
        Text {
            anchors.left: parent.left
            anchors.leftMargin: Metrics.space2
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Welcome")
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontTitle
            font.weight: Font.DemiBold
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: Metrics.space2
            spacing: Metrics.space1
            IconButton { glyph: "minus"; label: qsTr("Minimize"); onClicked: window.showMinimized() }
            IconButton { glyph: "close"; label: qsTr("Close"); onClicked: window.close() }
        }
    }

    RowLayout {
        anchors.top: titleBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Metrics.space6
        spacing: Metrics.space6

        ColumnLayout {
            Layout.preferredWidth: Metrics.welcomeColumn
            Layout.fillHeight: true
            spacing: Metrics.space4
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: Metrics.welcomeLogo
                height: Metrics.welcomeLogo
                radius: Metrics.radiusPanel
                color: Theme.bgPanel
                border.width: Metrics.hairline
                border.color: Theme.stroke
                Image {
                    anchors.centerIn: parent
                    width: 56
                    height: 56
                    source: "qrc:/icons/play.svg"
                    sourceSize: Qt.size(112, 112)
                    opacity: 0.8
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Lumina"
                color: Theme.textPrimary
                font.pixelSize: 24
                font.weight: Font.Light
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("A quiet, fast player for every file")
                color: Theme.textTertiary
                font.pixelSize: Metrics.fontSmall
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Metrics.space1
                Repeater {
                    model: [
                        { label: qsTr("Open File"), glyph: "folder" },
                        { label: qsTr("Open URL"), glyph: "link" },
                        { label: qsTr("Open Recent Folder"), glyph: "history" }
                    ]
                    delegate: Controls.ItemDelegate {
                        required property var modelData
                        required property int index
                        width: parent.width
                        height: 36
                        onClicked: { /* wired by host */ }
                        Accessible.name: modelData.label
                        background: Rectangle {
                            radius: Metrics.radiusControl
                            color: parent.hovered ? Theme.bgControlHover : "transparent"
                        }
                        contentItem: Row {
                            spacing: Metrics.space3
                            anchors.verticalCenter: parent.verticalCenter
                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                source: "qrc:/icons/" + modelData.glyph + ".svg"
                                sourceSize: Qt.size(Metrics.iconSize, Metrics.iconSize)
                                width: Metrics.iconSize
                                height: Metrics.iconSize
                                opacity: 0.8
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontBody
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Metrics.radiusPanel
            color: Theme.bgPanel
            border.width: Metrics.hairline
            border.color: Theme.stroke

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Metrics.space3
                spacing: Metrics.space2
                SectionHeader { title: qsTr("Recent files") }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: window.recentFiles
                    spacing: Metrics.space1
                    delegate: Controls.ItemDelegate {
                        required property var modelData
                        required property int index
                        width: parent.width
                        height: Metrics.welcomeRow
                        onClicked: window.openRequested(modelData.path)
                        Accessible.name: modelData.title
                        Accessible.role: Accessible.ListItem
                        background: Rectangle {
                            radius: Metrics.radiusControl
                            color: parent.hovered ? Theme.bgControlHover : "transparent"
                        }
                        contentItem: RowLayout {
                            spacing: Metrics.space3
                            Rectangle {
                                Layout.preferredWidth: 48
                                Layout.preferredHeight: 30
                                radius: Metrics.radiusControl - 2
                                color: Theme.bgControl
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
                        }
                    }
                }
                EmptyState {
                    visible: window.recentFiles.length === 0
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    glyph: "folder"
                    title: qsTr("No recent files")
                    message: qsTr("Drop a video or playlist here to start playing.")
                }
            }
        }
    }
}
