import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Controls.ApplicationWindow {
    id: window
    width: 520
    height: 480
    minimumWidth: 420
    minimumHeight: 320
    visible: false
    color: Theme.bgWindowSecondary
    title: qsTr("Inspector")
    font.family: Metrics.fontFamily
    palette.window: Theme.bgWindowSecondary
    palette.windowText: Theme.textPrimary
    palette.text: Theme.textPrimary
    palette.highlight: Theme.accent

    property var general: [
        { name: qsTr("Path"), value: Player.title },
        { name: qsTr("Duration"), value: Player.formatTime(Player.duration) },
        { name: qsTr("Video"), value: qsTr("1080p60 · yuv420p") },
        { name: qsTr("Audio"), value: qsTr("AAC 2.0 48 kHz") },
        { name: qsTr("Decoder"), value: "nvdec" }
    ]
    property var tracks: []
    property var properties: []
    property var stats: [
        { name: "fps", value: "59.94" },
        { name: "dropped", value: "0" },
        { name: "avsync", value: "0.000" },
        { name: "cache", value: qsTr("Local file") }
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Metrics.space4
        spacing: Metrics.space3

        TabBar {
            Layout.fillWidth: true
            model: [
                { label: qsTr("General"), glyph: "info" },
                { label: qsTr("Tracks"), glyph: "audio-tracks" },
                { label: qsTr("Properties"), glyph: "plugin" },
                { label: qsTr("Stats"), glyph: "history" }
            ]
            currentIndex: 0
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: table.implicitHeight
            ColumnLayout {
                id: table
                width: parent.width
                spacing: Metrics.space1
                Repeater {
                    model: [general, tracks, properties, stats][0]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Text {
                            Layout.preferredWidth: 140
                            text: modelData.name
                            color: Theme.textSecondary
                            font.family: Metrics.fontMono
                            font.pixelSize: Metrics.fontSmall
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.value
                            color: Theme.textPrimary
                            font.family: Metrics.fontMono
                            font.pixelSize: Metrics.fontSmall
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }
    }
}
