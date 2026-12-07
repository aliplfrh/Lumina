import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("General")

    PrefSection {
        title: qsTr("When media is opened")
        PrefRow {
            label: qsTr("Resume playback")
            caption: qsTr("Continue from where you stopped last time")
            keywords: "resume position watch later remember"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("Resume playback")
                model: [
                    { value: "never", label: qsTr("Start from the beginning") },
                    { value: "always", label: qsTr("Always resume") }
                ]
                currentValue: page.prefs ? page.prefs.resumeBehavior : "never"
                onActivated: value => { if (page.prefs) page.prefs.resumeBehavior = value }
            }
        }
        PrefRow {
            label: qsTr("Start paused")
            caption: qsTr("Wait for you to press Play after opening a file")
            keywords: "pause when opened autoplay"
            Switch {
                checked: page.prefs ? page.prefs.pauseOnOpen : false
                onToggled: if (page.prefs) page.prefs.pauseOnOpen = checked
            }
        }
        PrefRow {
            label: qsTr("Add other files in the folder to the playlist")
            caption: qsTr("Episodes and tracks next to the opened file play next, in name order")
            keywords: "sibling folder playlist autoload next episode"
            Switch {
                checked: page.prefs ? page.prefs.autoLoadSiblings : true
                onToggled: if (page.prefs) page.prefs.autoLoadSiblings = checked
            }
        }
    }

    PrefSection {
        title: qsTr("When playback finishes")
        PrefRow {
            label: qsTr("After the last item")
            caption: qsTr("What Lumina does once the playlist reaches the end")
            keywords: "after playback end finish quit loop keep open"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("After the last item")
                model: [
                    { value: "rewind", label: qsTr("Return to start") },
                    { value: "loop", label: qsTr("Play the playlist again") },
                    { value: "keep", label: qsTr("Stay on the last frame") },
                    { value: "quit", label: qsTr("Quit Lumina") }
                ]
                currentValue: page.prefs ? page.prefs.afterPlayback : "rewind"
                onActivated: value => { if (page.prefs) page.prefs.afterPlayback = value }
            }
        }
    }

    PrefSection {
        title: qsTr("Screenshots")
        footnote: qsTr("Press S while playing to capture a screenshot of the current frame.")
        PrefRow {
            label: qsTr("Save to")
            keywords: "screenshot folder location directory path"
            PathField {
                path: page.prefs ? page.prefs.screenshotFolder : ""
                placeholder: page.prefs ? page.prefs.defaultScreenshotFolder() : qsTr("Pictures\\Lumina")
                dialogTitle: qsTr("Choose screenshot folder")
                onPicked: path => { if (page.prefs) page.prefs.screenshotFolder = path }
            }
        }
        PrefRow {
            label: qsTr("Format")
            keywords: "screenshot png jpg jpeg webp image"
            SegmentedControl {
                width: Metrics.settingsControlWidth
                model: ["PNG", "JPEG", "WebP"]
                Binding on currentIndex {
                    value: Math.max(0, ["png", "jpg", "webp"].indexOf(page.prefs ? page.prefs.screenshotFormat : "png"))
                }
                onActivated: index => {
                    if (page.prefs)
                        page.prefs.screenshotFormat = ["png", "jpg", "webp"][index]
                }
            }
        }
        PrefRow {
            label: qsTr("Include subtitles")
            caption: qsTr("Burn visible subtitles into saved screenshots")
            keywords: "screenshot subtitles burn captions"
            Switch {
                checked: page.prefs ? page.prefs.screenshotIncludeSubtitles : true
                onToggled: if (page.prefs) page.prefs.screenshotIncludeSubtitles = checked
            }
        }
    }
}
