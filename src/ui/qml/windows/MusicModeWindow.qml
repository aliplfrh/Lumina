import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Controls.ApplicationWindow {
    id: window
    width: Metrics.musicWidth
    height: Metrics.musicHeight
    minimumWidth: 280
    minimumHeight: 160
    visible: false
    color: Theme.bgWindowSecondary
    title: qsTr("Music")
    font.family: Metrics.fontFamily
    palette.window: Theme.bgWindowSecondary
    palette.windowText: Theme.textPrimary
    palette.text: Theme.textPrimary
    palette.highlight: Theme.accent

    property bool artworkVisible: true
    property bool playlistVisible: false
    property bool stayOnTop: false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Metrics.space4
        spacing: Metrics.space3

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: qsTr("Music")
                color: Theme.textPrimary
                font.pixelSize: Metrics.fontTitle
                font.weight: Font.DemiBold
            }
            ToggleButton { glyph: "pin"; label: qsTr("Always on top"); toggled: window.stayOnTop; onToggled: window.stayOnTop = toggled }
            IconButton { glyph: "close"; label: qsTr("Close"); onClicked: window.close() }
        }

        Rectangle {
            visible: window.artworkVisible
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(240, width)
            radius: Metrics.radiusArtwork
            color: Theme.bgPanel
            border.width: Metrics.hairline
            border.color: Theme.stroke
            clip: true
            Image {
                anchors.fill: parent
                anchors.margins: Metrics.space2
                source: "qrc:/icons/doc/default-album-art.png"
                sourceSize: Qt.size(480, 480)
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: Player.title || qsTr("Untitled")
                color: Theme.textPrimary
                font.pixelSize: Metrics.fontTitle
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
            }
            Text {
                Layout.fillWidth: true
                text: qsTr("Unknown artist")
                color: Theme.textSecondary
                font.pixelSize: Metrics.fontSmall
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
            }
        }

        Slider {
            Layout.fillWidth: true
            label: qsTr("Music position")
            from: 0
            to: Math.max(Player.duration, 0.01)
            value: Player.position
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.space2
            Item { Layout.fillWidth: true }
            IconButton { glyph: "previous"; label: qsTr("Previous file"); onClicked: Player.nextFile(true) }
            IconButton {
                width: 44
                height: 44
                glyph: Player.paused ? "play" : "pause"
                glyphSize: Metrics.playGlyphSize
                label: Player.paused ? qsTr("Play") : qsTr("Pause")
                onClicked: Player.togglePause()
            }
            IconButton { glyph: "next"; label: qsTr("Next file"); onClicked: Player.nextFile() }
            IconButton { glyph: "volume"; label: qsTr("Mute"); onClicked: Player.toggleMute() }
            Item { Layout.fillWidth: true }
        }

        IconButton {
            Layout.fillWidth: true
            glyph: "playlist"
            label: window.playlistVisible ? qsTr("Hide playlist") : qsTr("Show playlist")
            onClicked: window.playlistVisible = !window.playlistVisible
        }
        SidebarList {
            visible: window.playlistVisible
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: Player.playlist
            currentIndex: -1
            onSelected: Player.playIndex(index)
        }
    }
}
