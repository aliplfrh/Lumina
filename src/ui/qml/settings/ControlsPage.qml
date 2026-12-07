import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Controls")

    PrefSection {
        title: qsTr("Seeking & speed")
        PrefRow {
            label: qsTr("Arrow key seek")
            caption: qsTr("How far Left and Right jump through the timeline")
            keywords: "arrow seek jump skip seconds left right"
            Stepper {
                from: 1
                to: 60
                step: 1
                decimals: 0
                suffix: qsTr(" s")
                label: qsTr("Arrow key seek")
                Binding on value {
                    value: page.prefs ? page.prefs.arrowSeek : 5
                }
                onChanged: v => { if (page.prefs) page.prefs.arrowSeek = Math.round(v) }
            }
        }
        PrefRow {
            label: qsTr("Fine seek (Shift + Arrow)")
            caption: qsTr("Smaller jump distance when holding Shift with Left or Right")
            keywords: "shift seek fine jump seconds precise"
            Stepper {
                from: 1
                to: 60
                step: 1
                decimals: 0
                suffix: qsTr(" s")
                label: qsTr("Fine seek")
                Binding on value {
                    value: page.prefs ? page.prefs.shiftSeek : 1
                }
                onChanged: v => { if (page.prefs) page.prefs.shiftSeek = Math.round(v) }
            }
        }
        PrefRow {
            label: qsTr("Playback speed step")
            caption: qsTr("Increment used by [ and ] to slow down or speed up playback")
            keywords: "speed step rate tempo bracket slower faster"
            Stepper {
                from: 0.05
                to: 1.0
                step: 0.05
                decimals: 2
                suffix: "×"
                label: qsTr("Playback speed step")
                Binding on value {
                    value: page.prefs ? page.prefs.speedStep : 0.25
                }
                onChanged: v => { if (page.prefs) page.prefs.speedStep = Math.round(v * 100) / 100 }
            }
        }
        PrefRow {
            label: qsTr("Volume step")
            caption: qsTr("Change per press of Up or Down, or each mouse wheel notch")
            keywords: "volume step up down increment"
            Stepper {
                from: 1
                to: 20
                step: 1
                decimals: 0
                suffix: "%"
                label: qsTr("Volume step")
                Binding on value {
                    value: page.prefs ? page.prefs.volumeStep : 5
                }
                onChanged: v => { if (page.prefs) page.prefs.volumeStep = Math.round(v) }
            }
        }
    }

    PrefSection {
        title: qsTr("Mouse")
        PrefRow {
            label: qsTr("Single click toggles play/pause")
            caption: qsTr("Click anywhere on the video surface to pause or resume")
            keywords: "click pause play mouse single"
            Switch {
                checked: page.prefs ? page.prefs.clickToPause : true
                onToggled: if (page.prefs) page.prefs.clickToPause = checked
            }
        }
        PrefRow {
            label: qsTr("Double-click toggles fullscreen")
            caption: qsTr("Double-click the video to enter or leave fullscreen")
            keywords: "double click fullscreen mouse"
            Switch {
                checked: page.prefs ? page.prefs.doubleClickFullscreen : true
                onToggled: if (page.prefs) page.prefs.doubleClickFullscreen = checked
            }
        }
        PrefRow {
            label: qsTr("Scroll wheel")
            caption: qsTr("Action performed when scrolling over the video")
            keywords: "scroll wheel mouse volume seek nothing"
            SegmentedControl {
                width: Metrics.settingsControlWidth
                model: [qsTr("Volume"), qsTr("Seek"), qsTr("Nothing")]
                Binding on currentIndex {
                    value: Math.max(0, ["volume", "seek", "none"].indexOf(page.prefs ? page.prefs.scrollAction : "volume"))
                }
                onActivated: index => {
                    if (page.prefs)
                        page.prefs.scrollAction = ["volume", "seek", "none"][index]
                }
            }
        }
    }
}
