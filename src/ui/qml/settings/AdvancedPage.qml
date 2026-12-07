import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Advanced")

    PrefSection {
        title: qsTr("Logging")
        PrefRow {
            label: qsTr("mpv log level")
            caption: qsTr("Controls how much diagnostic output libmpv writes to the log")
            keywords: "log level mpv debug warn info verbose diagnostics"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("mpv log level")
                model: [
                    { value: "warn", label: qsTr("Warnings only") },
                    { value: "info", label: qsTr("Info") },
                    { value: "v", label: qsTr("Verbose") },
                    { value: "no", label: qsTr("Disabled") }
                ]
                currentValue: page.prefs ? page.prefs.mpvLogLevel : "warn"
                onActivated: value => { if (page.prefs) page.prefs.mpvLogLevel = value }
            }
        }
    }

    PrefSection {
        title: qsTr("Additional mpv options")
        footnote: qsTr("Changes apply immediately where supported by libmpv. Lines starting with # are ignored. Startup-only options take effect on the next launch.")

        PrefRow {
            label: qsTr("Custom options")
            caption: qsTr("Pass raw key=value properties directly to libmpv")
            keywords: "extra mpv options config custom properties scale dither"
            belowVisible: true
            below: [
                Rectangle {
                    width: parent ? parent.width : 0
                    height: 128
                    radius: Metrics.radiusControl
                    color: Theme.bgControl
                    border.width: optionsArea.activeFocus ? Metrics.focusRing : Metrics.hairline
                    border.color: optionsArea.activeFocus ? Theme.accent : Theme.stroke
                    clip: true

                    Timer {
                        id: commitTimer
                        interval: 400
                        onTriggered: {
                            if (page.prefs && page.prefs.extraMpvOptions !== optionsArea.text)
                                page.prefs.extraMpvOptions = optionsArea.text
                        }
                    }

                    Controls.ScrollView {
                        anchors.fill: parent
                        anchors.margins: Metrics.space1
                        clip: true

                        Controls.TextArea {
                            id: optionsArea
                            font.family: Metrics.fontMono
                            font.pixelSize: Metrics.fontSmall
                            color: Theme.textPrimary
                            placeholderTextColor: Theme.textTertiary
                            selectionColor: Theme.highlight
                            wrapMode: TextEdit.NoWrap
                            placeholderText: qsTr("One option per line, e.g.\nscale=ewa_lanczossharp\ndither-depth=auto")
                            Accessible.name: qsTr("Additional mpv options")
                            background: null

                            Binding on text {
                                value: page.prefs ? page.prefs.extraMpvOptions : ""
                                when: !optionsArea.activeFocus
                            }

                            onTextChanged: {
                                if (activeFocus)
                                    commitTimer.restart()
                            }
                            onActiveFocusChanged: {
                                if (!activeFocus && commitTimer.running) {
                                    commitTimer.stop()
                                    if (page.prefs && page.prefs.extraMpvOptions !== text)
                                        page.prefs.extraMpvOptions = text
                                }
                            }
                        }
                    }
                }
            ]
        }
    }
}
