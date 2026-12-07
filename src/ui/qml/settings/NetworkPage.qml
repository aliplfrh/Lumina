import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Network")

    readonly property bool cacheOn: page.prefs ? page.prefs.cacheEnabled : true

    PrefSection {
        title: qsTr("Cache")
        footnote: qsTr("Applies to network streams and remote URLs. Local files bypass the network cache.")

        PrefRow {
            label: qsTr("Enable stream cache")
            caption: qsTr("Buffer ahead in memory to smooth out network jitter")
            keywords: "cache buffer network stream online url"
            Switch {
                checked: page.cacheOn
                onToggled: if (page.prefs) page.prefs.cacheEnabled = checked
            }
        }
        PrefRow {
            label: qsTr("Read-ahead duration")
            caption: qsTr("How many seconds of video to buffer ahead of playback")
            keywords: "cache seconds duration buffer readahead"
            Stepper {
                from: 5
                to: 600
                step: 15
                decimals: 0
                suffix: qsTr(" s")
                label: qsTr("Read-ahead duration")
                enabled: page.cacheOn
                opacity: enabled ? 1 : 0.45
                Binding on value {
                    value: page.prefs ? page.prefs.cacheSeconds : 150
                }
                onChanged: v => { if (page.prefs) page.prefs.cacheSeconds = Math.round(v) }
            }
        }
        PrefRow {
            label: qsTr("Maximum demuxer memory")
            caption: qsTr("Upper memory limit for buffered stream packets")
            keywords: "demuxer memory ram mib mb cache size"
            Stepper {
                from: 32
                to: 512
                step: 32
                decimals: 0
                suffix: qsTr(" MiB")
                label: qsTr("Maximum demuxer memory")
                enabled: page.cacheOn
                opacity: enabled ? 1 : 0.45
                Binding on value {
                    value: page.prefs ? page.prefs.demuxerMaxMb : 150
                }
                onChanged: v => { if (page.prefs) page.prefs.demuxerMaxMb = Math.round(v) }
            }
        }
    }
}
