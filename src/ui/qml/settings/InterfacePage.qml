import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Interface")

    PrefSection {
        title: qsTr("Window")
        PrefRow {
            label: qsTr("Resize window on open")
            caption: qsTr("How the window adjusts to a newly opened video's dimensions")
            keywords: "resize window fit screen keep size open"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("Resize window on open")
                model: [
                    { value: "fit", label: qsTr("Fit to video") },
                    { value: "keep", label: qsTr("Keep current size") },
                    { value: "screen", label: qsTr("Fit to screen") }
                ]
                currentValue: page.prefs ? page.prefs.resizeOnOpen : "fit"
                onActivated: value => { if (page.prefs) page.prefs.resizeOnOpen = value }
            }
        }
        PrefRow {
            label: qsTr("Animate window resize")
            caption: qsTr("Smoothly transition the window when adapting to video dimensions")
            keywords: "animate resize window motion transition"
            Switch {
                checked: page.prefs ? page.prefs.animateWindowResize : true
                onToggled: if (page.prefs) page.prefs.animateWindowResize = checked
            }
        }
        PrefRow {
            label: qsTr("Lock video aspect ratio")
            caption: qsTr("Keep the window proportioned to the video when resizing")
            keywords: "aspect ratio lock letterbox window"
            Switch {
                checked: page.prefs ? page.prefs.lockAspect : true
                onToggled: if (page.prefs) page.prefs.lockAspect = checked
            }
        }
        PrefRow {
            label: qsTr("Switch to Music Mode")
            caption: qsTr("Open audio in the music player and return to the main window for video")
            keywords: "music mode automatic switch audio mini player artwork"
            Switch {
                Accessible.name: qsTr("Switch to Music Mode for audio")
                checked: page.prefs ? page.prefs.autoMusicMode : true
                onToggled: if (page.prefs) page.prefs.autoMusicMode = checked
            }
        }
        PrefRow {
            label: qsTr("Stay on top")
            caption: qsTr("Keep the player window above other windows while playing")
            keywords: "always on top float pin window"
            Switch {
                checked: page.prefs ? page.prefs.stayOnTop : false
                onToggled: if (page.prefs) page.prefs.stayOnTop = checked
            }
        }
    }

    PrefSection {
        title: qsTr("On-screen controller")
        PrefRow {
            label: qsTr("Position")
            caption: qsTr("Float over the video or keep controls visible below it")
            keywords: "osc controller bar position bottom top docked"
            SegmentedControl {
                id: oscPositionControl
                width: Metrics.settingsControlWidth
                readonly property var positions: ["bottom", "top", "docked"]
                model: [qsTr("Bottom"), qsTr("Top"), qsTr("Docked")]
                Binding on currentIndex {
                    value: page.prefs ? oscPositionControl.positions.indexOf(page.prefs.oscPosition) : 0
                }
                onActivated: index => {
                    if (page.prefs)
                        page.prefs.oscPosition = positions[index]
                }
            }
        }
        PrefRow {
            label: qsTr("Auto-hide after")
            caption: qsTr("Delay before floating controls fade out when the pointer stops moving")
            keywords: "autohide hide timeout seconds osc fade fast speed"
            Stepper {
                enabled: !page.prefs || page.prefs.oscPosition !== "docked"
                from: 0.5
                to: 10.0
                step: 0.5
                decimals: 1
                suffix: qsTr(" s")
                label: qsTr("Auto-hide after")
                Binding on value {
                    value: page.prefs ? page.prefs.autoHideSeconds : 1.5
                }
                onChanged: v => { if (page.prefs) page.prefs.autoHideSeconds = Math.round(v * 10) / 10 }
            }
        }
        PrefRow {
            label: qsTr("Show remaining time")
            caption: qsTr("Display time left instead of total duration in the controller")
            keywords: "remaining time duration countdown clock"
            Switch {
                checked: page.prefs ? page.prefs.showRemaining : false
                onToggled: if (page.prefs) page.prefs.showRemaining = checked
            }
        }
    }

    PrefSection {
        title: qsTr("Visual effects")
        PrefRow {
            label: qsTr("Blur translucent surfaces")
            caption: qsTr("Soften video behind the floating controller and sidebars")
            keywords: "blur glass translucency backdrop acrylic"
            Switch {
                checked: page.prefs ? page.prefs.blurBackground : true
                onToggled: if (page.prefs) page.prefs.blurBackground = checked
            }
        }
        PrefRow {
            label: qsTr("Reduce transparency and motion")
            caption: qsTr("Use higher-opacity surfaces and simpler transitions")
            keywords: "reduce motion effects accessibility transparency performance"
            Switch {
                checked: page.prefs ? page.prefs.reduceEffects : false
                onToggled: if (page.prefs) page.prefs.reduceEffects = checked
            }
        }
    }
}
