import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

Rectangle {
    id: panel
    property var mainWindow: null
    color: "transparent"

    property real brightness: 0
    property real contrast: 0
    property real saturation: 0
    property real gamma: 0
    property real hue: 0
    property real subtitleDelay: 0
    property real subtitleSize: 42
    property real audioDelay: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Metrics.space2
        spacing: Metrics.space2

        TabBar {
            id: tabs
            Layout.fillWidth: true
            model: [
                { label: qsTr("Video"), glyph: "video" },
                { label: qsTr("Audio"), glyph: "audio" },
                { label: qsTr("Subtitles"), glyph: "subtitles" }
            ]
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: videoPane.visible ? videoPane.implicitHeight
                          : audioPane.visible ? audioPane.implicitHeight : subtitlePane.implicitHeight

            ColumnLayout {
                id: videoPane
                visible: tabs.currentIndex === 0
                width: parent.width
                spacing: Metrics.space2

                SectionHeader { title: qsTr("Playback speed") }
                FormRow {
                    label: qsTr("Speed")
                    caption: qsTr("Double-click the slider to reset")
                    Slider {
                        width: 180
                        from: 0.25
                        to: 4
                        stepSize: 0.25
                        value: Player.speed
                        defaultValue: 1
                        onValueAdjusted: Player.setSpeed(value)
                    }
                }
                SectionHeader { title: qsTr("Aspect ratio") }
                SegmentedControl {
                    width: parent.width
                    model: [qsTr("Default"), "4:3", "16:9", "16:10", "21:9"]
                    currentIndex: 0
                }
                SectionHeader { title: qsTr("Colour") }
                Repeater {
                    model: [
                        { label: qsTr("Brightness"), min: -100, max: 100, value: panel.brightness },
                        { label: qsTr("Contrast"), min: -100, max: 100, value: panel.contrast },
                        { label: qsTr("Saturation"), min: 0, max: 200, value: panel.saturation },
                        { label: qsTr("Gamma"), min: -100, max: 100, value: panel.gamma },
                        { label: qsTr("Hue"), min: -180, max: 180, value: panel.hue }
                    ]
                    delegate: FormRow {
                        required property var modelData
                        label: modelData.label
                        Slider {
                            width: 150
                            from: modelData.min
                            to: modelData.max
                            value: modelData.value
                            defaultValue: 0
                        }
                    }
                }
                Controls.Button {
                    text: qsTr("Reset all video settings")
                    flat: true
                    onClicked: {
                        panel.brightness = 0
                        panel.contrast = 0
                        panel.saturation = 0
                        panel.gamma = 0
                        panel.hue = 0
                        Player.setSpeed(1)
                    }
                }
            }

            ColumnLayout {
                id: audioPane
                visible: tabs.currentIndex === 1
                width: parent.width
                spacing: Metrics.space2
                SectionHeader { title: qsTr("Audio") }
                FormRow {
                    label: qsTr("Volume")
                    Slider {
                        width: 180
                        from: 0
                        to: 100
                        value: Player.volume
                        defaultValue: 100
                        onValueAdjusted: Player.setVolume(value)
                    }
                }
                FormRow {
                    label: qsTr("Mute")
                    ToggleButton { glyph: "muted"; label: qsTr("Mute"); toggled: Player.muted; onToggled: Player.toggleMute() }
                }
                FormRow {
                    label: qsTr("Audio delay")
                    Stepper {
                        value: panel.audioDelay
                        step: 0.1
                        decimals: 1
                        suffix: " s"
                        onChanged: panel.audioDelay = value
                    }
                }
                SectionHeader { title: qsTr("Output device") }
                PopUpButton { text: qsTr("System default"); model: [qsTr("System default")] }
            }

            ColumnLayout {
                id: subtitlePane
                visible: tabs.currentIndex === 2
                width: parent.width
                spacing: Metrics.space2
                SectionHeader { title: qsTr("Subtitles") }
                FormRow {
                    label: qsTr("Delay")
                    Stepper {
                        value: panel.subtitleDelay
                        step: 0.1
                        decimals: 1
                        suffix: " s"
                        onChanged: panel.subtitleDelay = value
                    }
                }
                FormRow {
                    label: qsTr("Text size")
                    Slider {
                        width: 180
                        from: 12
                        to: 96
                        value: panel.subtitleSize
                        defaultValue: 42
                        onValueAdjusted: panel.subtitleSize = value
                    }
                }
                FormRow {
                    label: qsTr("Font")
                    FontPicker { }
                }
                FormRow {
                    label: qsTr("Text colour")
                    ColorWell { value: "#FFFFFF"; label: qsTr("Text colour") }
                }
                Controls.Button {
                    text: qsTr("Load external subtitle…")
                    flat: true
                    onClicked: panel.mainWindow.subtitleDialog.open()
                }
            }
        }
    }
}
