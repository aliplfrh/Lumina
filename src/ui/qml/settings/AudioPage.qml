import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Audio")

    PrefSection {
        title: qsTr("Volume")
        PrefRow {
            label: qsTr("Maximum volume")
            caption: qsTr("Allow boosting quiet recordings above 100%")
            keywords: "max volume boost gain loud"
            Stepper {
                from: 100
                to: 200
                step: 10
                decimals: 0
                suffix: "%"
                label: qsTr("Maximum volume")
                Binding on value {
                    value: page.prefs ? page.prefs.maxVolume : 130
                }
                onChanged: v => { if (page.prefs) page.prefs.maxVolume = Math.round(v) }
            }
        }
        PrefRow {
            label: qsTr("Remember last volume")
            caption: qsTr("Keep the volume you set across restarts until you change it again")
            keywords: "remember last volume save persist startup"
            Switch {
                checked: page.prefs ? page.prefs.rememberVolume : true
                onToggled: if (page.prefs) page.prefs.rememberVolume = checked
            }
        }
        PrefRow {
            label: qsTr("Initial volume")
            caption: qsTr("Used when Remember last volume is turned off")
            keywords: "initial startup default volume level"
            Stepper {
                enabled: page.prefs ? !page.prefs.rememberVolume : false
                opacity: enabled ? 1.0 : 0.45
                from: 0
                to: 100
                step: 5
                decimals: 0
                suffix: "%"
                label: qsTr("Initial volume")
                Binding on value {
                    value: page.prefs ? page.prefs.initialVolume : 100
                }
                onChanged: v => { if (page.prefs) page.prefs.initialVolume = Math.round(v) }
            }
        }
        PrefRow {
            label: qsTr("Mute on startup")
            caption: qsTr("Start with audio muted until you unmute or raise volume")
            keywords: "mute startup silent"
            Switch {
                checked: page.prefs ? page.prefs.muteOnStart : false
                onToggled: if (page.prefs) page.prefs.muteOnStart = checked
            }
        }
    }

    PrefSection {
        title: qsTr("Playback")
        PrefRow {
            label: qsTr("Pitch correction")
            caption: qsTr("Keep voices natural when playing faster or slower than 1×")
            keywords: "pitch correction speed tempo voice"
            Switch {
                checked: page.prefs ? page.prefs.audioPitchCorrection : true
                onToggled: if (page.prefs) page.prefs.audioPitchCorrection = checked
            }
        }
        PrefRow {
            label: qsTr("Preferred audio languages")
            caption: qsTr("Comma-separated ISO 639 codes tried in order when a file has multiple tracks")
            keywords: "language audio track alang iso code"
            Controls.TextField {
                id: alangField
                width: Metrics.settingsControlWidth
                implicitHeight: Metrics.hitSmall
                leftPadding: Metrics.space2 + 2
                rightPadding: Metrics.space2 + 2
                font.pixelSize: Metrics.fontBody
                color: Theme.textPrimary
                placeholderTextColor: Theme.textTertiary
                selectionColor: Theme.highlight
                placeholderText: qsTr("e.g. eng, ind, jpn")
                Accessible.name: qsTr("Preferred audio languages")
                Binding on text {
                    value: page.prefs ? page.prefs.preferredAudioLanguage : ""
                    when: !alangField.activeFocus
                }
                onTextEdited: if (page.prefs) page.prefs.preferredAudioLanguage = text
                background: Rectangle {
                    radius: Metrics.radiusControl
                    color: Theme.bgControl
                    border.width: alangField.activeFocus ? Metrics.focusRing : Metrics.hairline
                    border.color: alangField.activeFocus ? Theme.accent : Theme.stroke
                }
            }
        }
    }
}
