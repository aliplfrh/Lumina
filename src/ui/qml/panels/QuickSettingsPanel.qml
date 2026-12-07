import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

/* Quick Settings sidebar (Video / Audio / Subtitles) with live mpv wiring
   and a footer action to open the full Preferences window (Ctrl+P). */
Item {
    id: panel
    property var mainWindow: null

    property int aspectIndex: 0
    property real brightness: 0
    property real contrast: 0
    property real saturation: 0
    property real gamma: 0
    property real hue: 0
    property real audioDelay: 0
    property real subtitleDelay: 0

    readonly property var aspectValues: ["-1", "4:3", "16:9", "16:10", "21:9"]

    function setMpv(prop, val) {
        if (typeof Player !== "undefined" && Player.setProperty)
            Player.setProperty(prop, String(val))
    }

    component Card: Rectangle {
        default property alias content: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + Metrics.space3 * 2
        radius: Metrics.settingsCardRadius
        color: Theme.bgCard
        border.width: Metrics.hairline
        border.color: Theme.stroke
        ColumnLayout {
            id: inner
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Metrics.space3
            spacing: Metrics.space2
        }
    }

    component CardLabel: Text {
        color: Theme.textSecondary
        font.pixelSize: Metrics.fontSmall
        font.weight: Font.DemiBold
        Layout.leftMargin: 2
        Layout.topMargin: Metrics.space1
    }

    component EqRow: RowLayout {
        id: eqRow
        property string label: ""
        property real from: -100
        property real to: 100
        property real value: 0
        property real defaultValue: 0
        signal adjusted(real v)

        Layout.fillWidth: true
        spacing: Metrics.space2

        Text {
            Layout.preferredWidth: 68
            text: eqRow.label
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontSmall
        }
        Slider {
            id: eqSlider
            Layout.fillWidth: true
            from: eqRow.from
            to: eqRow.to
            value: eqRow.value
            defaultValue: eqRow.defaultValue
            onValueAdjusted: value => eqRow.adjusted(Math.round(value))
        }
        Text {
            Layout.preferredWidth: 32
            horizontalAlignment: Text.AlignRight
            text: Math.round(eqRow.value)
            color: eqRow.value === eqRow.defaultValue ? Theme.textTertiary : Theme.textPrimary
            font.pixelSize: Metrics.fontCaption
            font.features: { "tnum": 1 }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: Metrics.space3
            spacing: Metrics.space3

            TabBar {
                id: tabs
                Layout.fillWidth: true
                model: [
                    { label: qsTr("Video"), glyph: "video" },
                    { label: qsTr("Audio"), glyph: "audio" },
                    { label: qsTr("Subtitles"), glyph: "subtitles" }
                ]
            }

            Controls.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                clip: true
                Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

                // --- Video ---
                ColumnLayout {
                    id: videoPane
                    visible: tabs.currentIndex === 0
                    width: parent.width
                    spacing: Metrics.space2

                    CardLabel { text: qsTr("Playback speed") }
                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Metrics.space2
                            Slider {
                                Layout.fillWidth: true
                                from: 0.25
                                to: 4.0
                                stepSize: 0.25
                                value: Player.speed
                                defaultValue: 1.0
                                onValueAdjusted: value => Player.setSpeed(value)
                            }
                            Text {
                                Layout.preferredWidth: 40
                                horizontalAlignment: Text.AlignRight
                                text: Player.speed.toFixed(2) + "×"
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontSmall
                                font.features: { "tnum": 1 }
                            }
                        }
                        Text {
                            text: qsTr("Double-click any slider to reset")
                            color: Theme.textTertiary
                            font.pixelSize: Metrics.fontCaption
                        }
                    }

                    CardLabel { text: qsTr("Aspect ratio") }
                    SegmentedControl {
                        Layout.fillWidth: true
                        model: [qsTr("Auto"), "4:3", "16:9", "16:10", "21:9"]
                        currentIndex: panel.aspectIndex
                        onActivated: index => {
                            panel.aspectIndex = index
                            panel.setMpv("video-aspect-override", panel.aspectValues[index])
                        }
                    }

                    CardLabel { text: qsTr("Equalizer") }
                    Card {
                        EqRow {
                            label: qsTr("Brightness")
                            value: panel.brightness
                            onAdjusted: v => { panel.brightness = v; panel.setMpv("brightness", v) }
                        }
                        EqRow {
                            label: qsTr("Contrast")
                            value: panel.contrast
                            onAdjusted: v => { panel.contrast = v; panel.setMpv("contrast", v) }
                        }
                        EqRow {
                            label: qsTr("Saturation")
                            value: panel.saturation
                            onAdjusted: v => { panel.saturation = v; panel.setMpv("saturation", v) }
                        }
                        EqRow {
                            label: qsTr("Gamma")
                            value: panel.gamma
                            onAdjusted: v => { panel.gamma = v; panel.setMpv("gamma", v) }
                        }
                        EqRow {
                            label: qsTr("Hue")
                            value: panel.hue
                            onAdjusted: v => { panel.hue = v; panel.setMpv("hue", v) }
                        }
                    }

                    PushButton {
                        Layout.fillWidth: true
                        Layout.topMargin: Metrics.space1
                        text: qsTr("Reset video adjustments")
                        onClicked: {
                            panel.aspectIndex = 0
                            panel.brightness = 0
                            panel.contrast = 0
                            panel.saturation = 0
                            panel.gamma = 0
                            panel.hue = 0
                            panel.setMpv("video-aspect-override", "-1")
                            panel.setMpv("brightness", 0)
                            panel.setMpv("contrast", 0)
                            panel.setMpv("saturation", 0)
                            panel.setMpv("gamma", 0)
                            panel.setMpv("hue", 0)
                            Player.setSpeed(1)
                        }
                    }
                }

                // --- Audio ---
                ColumnLayout {
                    id: audioPane
                    visible: tabs.currentIndex === 1
                    width: parent.width
                    spacing: Metrics.space2

                    CardLabel { text: qsTr("Volume") }
                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Metrics.space2
                            Slider {
                                Layout.fillWidth: true
                                from: 0
                                to: typeof Prefs !== "undefined" ? Prefs.maxVolume : 130
                                value: Player.volume
                                defaultValue: 100
                                onValueAdjusted: value => Player.setVolume(value)
                            }
                            Text {
                                Layout.preferredWidth: 40
                                horizontalAlignment: Text.AlignRight
                                text: Math.round(Player.volume) + "%"
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontSmall
                                font.features: { "tnum": 1 }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: Metrics.hairline; color: Theme.separator }
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Mute")
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontBody
                            }
                            Switch {
                                checked: Player.muted
                                onToggled: Player.toggleMute()
                            }
                        }
                    }

                    CardLabel { text: qsTr("Sync") }
                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Audio delay")
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontBody
                            }
                            Stepper {
                                value: panel.audioDelay
                                from: -10
                                to: 10
                                step: 0.1
                                decimals: 1
                                suffix: " s"
                                onChanged: v => {
                                    panel.audioDelay = v
                                    panel.setMpv("audio-delay", v.toFixed(2))
                                }
                            }
                        }
                    }
                }

                // --- Subtitles ---
                ColumnLayout {
                    id: subtitlePane
                    visible: tabs.currentIndex === 2
                    width: parent.width
                    spacing: Metrics.space2

                    CardLabel { text: qsTr("Timing") }
                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Subtitle delay")
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontBody
                            }
                            Stepper {
                                value: panel.subtitleDelay
                                from: -30
                                to: 30
                                step: 0.1
                                decimals: 1
                                suffix: " s"
                                onChanged: v => {
                                    panel.subtitleDelay = v
                                    panel.setMpv("sub-delay", v.toFixed(2))
                                }
                            }
                        }
                    }

                    CardLabel { text: qsTr("Appearance") }
                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Metrics.space2
                            Text {
                                Layout.preferredWidth: 52
                                text: qsTr("Size")
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontSmall
                            }
                            Slider {
                                Layout.fillWidth: true
                                from: 16
                                to: 96
                                value: typeof Prefs !== "undefined" ? Prefs.subtitleSize : 42
                                defaultValue: 42
                                onValueAdjusted: value => {
                                    if (typeof Prefs !== "undefined")
                                        Prefs.subtitleSize = Math.round(value)
                                }
                            }
                            Text {
                                Layout.preferredWidth: 36
                                horizontalAlignment: Text.AlignRight
                                text: (typeof Prefs !== "undefined" ? Prefs.subtitleSize : 42) + "px"
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontCaption
                                font.features: { "tnum": 1 }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: Metrics.hairline; color: Theme.separator }
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Text colour")
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontBody
                            }
                            ColorWell {
                                value: typeof Prefs !== "undefined" ? Prefs.subtitleColor : "#FFFFFF"
                                label: qsTr("Text colour")
                                onColorChanged: c => {
                                    if (typeof Prefs !== "undefined")
                                        Prefs.subtitleColor = c.toString()
                                }
                            }
                        }
                    }

                    PushButton {
                        Layout.fillWidth: true
                        Layout.topMargin: Metrics.space1
                        text: qsTr("Load external subtitle…")
                        enabled: panel.mainWindow !== null
                        onClicked: if (panel.mainWindow) panel.mainWindow.subtitleDialog.open()
                    }
                }
            }
        }

        // Footer: direct entry into the full 10-tab Settings window.
        Rectangle {
            Layout.fillWidth: true
            height: Metrics.hairline
            color: Theme.separator
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Metrics.hitMedium + Metrics.space3 * 2
            PushButton {
                anchors.fill: parent
                anchors.margins: Metrics.space3
                glyph: "settings"
                text: qsTr("All Settings…")
                enabled: panel.mainWindow !== null
                onClicked: if (panel.mainWindow) panel.mainWindow.openSettings()
            }
        }
    }
}
