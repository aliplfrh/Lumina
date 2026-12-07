import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Subtitles")

    PrefSection {
        title: qsTr("Loading")
        PrefRow {
            label: qsTr("Auto-load external subtitles")
            caption: qsTr("Match subtitle files next to the video automatically")
            keywords: "autoload external subtitles srt ass vtt fuzzy exact"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("Auto-load external subtitles")
                model: [
                    { value: "fuzzy", label: qsTr("Fuzzy match") },
                    { value: "exact", label: qsTr("Exact name") },
                    { value: "no", label: qsTr("Disabled") }
                ]
                currentValue: page.prefs ? page.prefs.autoLoadSubtitles : "fuzzy"
                onActivated: value => { if (page.prefs) page.prefs.autoLoadSubtitles = value }
            }
        }
        PrefRow {
            label: qsTr("Preferred subtitle languages")
            caption: qsTr("Comma-separated ISO 639 codes selected automatically when available")
            keywords: "language subtitle slang iso code"
            Controls.TextField {
                id: slangField
                width: Metrics.settingsControlWidth
                implicitHeight: Metrics.hitSmall
                leftPadding: Metrics.space2 + 2
                rightPadding: Metrics.space2 + 2
                font.pixelSize: Metrics.fontBody
                color: Theme.textPrimary
                placeholderTextColor: Theme.textTertiary
                selectionColor: Theme.highlight
                placeholderText: qsTr("e.g. ind, eng")
                Accessible.name: qsTr("Preferred subtitle languages")
                Binding on text {
                    value: page.prefs ? page.prefs.preferredSubtitleLanguage : ""
                    when: !slangField.activeFocus
                }
                onTextEdited: if (page.prefs) page.prefs.preferredSubtitleLanguage = text
                background: Rectangle {
                    radius: Metrics.radiusControl
                    color: Theme.bgControl
                    border.width: slangField.activeFocus ? Metrics.focusRing : Metrics.hairline
                    border.color: slangField.activeFocus ? Theme.accent : Theme.stroke
                }
            }
        }
    }

    PrefSection {
        title: qsTr("Appearance")
        footnote: qsTr("Styling applies to plain-text subtitles (SRT, VTT). Styled ASS/SSA tracks keep their own typography.")

        PrefRow {
            label: qsTr("Preview")
            caption: qsTr("Live preview of font, colour, outline, and vertical placement")
            keywords: "preview subtitle appearance style sample"
            belowVisible: true
            below: [
                Rectangle {
                    id: cinemaPreview
                    width: parent ? parent.width : 0
                    height: Math.max(120, Math.min(200, Math.round(width * 9 / 16)))
                    radius: Metrics.radiusControl + 2
                    color: "#101216"
                    border.width: Metrics.hairline
                    border.color: Theme.stroke
                    clip: true

                    // Subtle cinema vignette gradient
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
                            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.03) }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.48) }
                        }
                    }

                    Text {
                        id: sampleSubtitle
                        readonly property int subPos: page.prefs ? page.prefs.subtitlePosition : 95
                        readonly property int subSize: page.prefs ? page.prefs.subtitleSize : 42
                        width: parent.width - Metrics.space6 * 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: {
                            const pad = Metrics.space2
                            const usable = Math.max(0, parent.height - height - pad * 2)
                            return pad + usable * (Math.max(0, Math.min(100, subPos)) / 100.0)
                        }
                        text: qsTr("The quick brown fox jumps over the lazy dog.")
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        font.family: page.prefs && page.prefs.subtitleFont !== ""
                                     ? page.prefs.subtitleFont : Metrics.fontFamily
                        font.pixelSize: Math.max(11, Math.round(subSize * 0.42))
                        color: page.prefs ? page.prefs.subtitleColor : "#FFFFFF"
                        style: Text.Outline
                        styleColor: page.prefs ? page.prefs.subtitleBorder : "#000000"
                    }
                }
            ]
        }

        PrefRow {
            label: qsTr("Font family")
            keywords: "font typeface family subtitle"
            FontPicker {
                id: fontPicker
                width: Metrics.settingsControlWidth
                label: qsTr("Font family")
                model: [qsTr("System default")].concat(Qt.fontFamilies())

                function syncFromPrefs() {
                    if (!page.prefs || page.prefs.subtitleFont === "") {
                        currentIndex = 0
                        return
                    }
                    const idx = model.indexOf(page.prefs.subtitleFont)
                    currentIndex = idx >= 0 ? idx : 0
                }

                Component.onCompleted: syncFromPrefs()
                Connections {
                    target: page.prefs
                    function onSubtitleFontChanged() { fontPicker.syncFromPrefs() }
                }
                onCurrentIndexChanged: {
                    if (!page.prefs || currentIndex < 0)
                        return
                    const chosen = currentIndex === 0 ? "" : model[currentIndex]
                    if (page.prefs.subtitleFont !== chosen)
                        page.prefs.subtitleFont = chosen
                }
            }
        }

        PrefRow {
            label: qsTr("Font size")
            keywords: "size scale subtitle text"
            Stepper {
                from: 16
                to: 96
                step: 2
                decimals: 0
                suffix: qsTr(" px")
                label: qsTr("Font size")
                Binding on value {
                    value: page.prefs ? page.prefs.subtitleSize : 42
                }
                onChanged: v => { if (page.prefs) page.prefs.subtitleSize = Math.round(v) }
            }
        }

        PrefRow {
            label: qsTr("Text colour")
            keywords: "color colour fill text subtitle"
            ColorWell {
                label: qsTr("Subtitle text colour")
                Binding on value {
                    value: page.prefs ? page.prefs.subtitleColor : "#FFFFFF"
                }
                onColorChanged: c => { if (page.prefs) page.prefs.subtitleColor = c.toString() }
            }
        }

        PrefRow {
            label: qsTr("Outline colour")
            keywords: "border outline stroke shadow colour color subtitle"
            ColorWell {
                label: qsTr("Subtitle outline colour")
                Binding on value {
                    value: page.prefs ? page.prefs.subtitleBorder : "#000000"
                }
                onColorChanged: c => { if (page.prefs) page.prefs.subtitleBorder = c.toString() }
            }
        }

        PrefRow {
            label: qsTr("Vertical position")
            caption: qsTr("0% places subtitles at the top of the frame; 100% at the bottom")
            keywords: "position vertical margin bottom top subtitle"
            Stepper {
                from: 0
                to: 100
                step: 5
                decimals: 0
                suffix: "%"
                label: qsTr("Vertical position")
                Binding on value {
                    value: page.prefs ? page.prefs.subtitlePosition : 95
                }
                onChanged: v => { if (page.prefs) page.prefs.subtitlePosition = Math.round(v) }
            }
        }
    }
}
