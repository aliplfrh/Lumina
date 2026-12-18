import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    signal defaultAppsRequested()
    title: qsTr("General")

    PrefSection {
        title: qsTr("When media is opened")
        PrefRow {
            label: qsTr("Default media player")
            caption: qsTr("See which files open in Lumina and change Windows defaults.")
            keywords: "default apps file types association windows"
            PushButton {
                text: qsTr("Manage File Types…")
                onClicked: page.defaultAppsRequested()
            }
        }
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
        title: qsTr("Window & instances")
        PrefRow {
            label: qsTr("Use a single window")
            caption: qsTr("Opening files from File Explorer reuses the running Lumina window instead of launching a new one")
            keywords: "single instance window reuse explorer multiple"
            Switch {
                checked: page.prefs ? page.prefs.singleInstance : true
                onToggled: if (page.prefs) page.prefs.singleInstance = checked
            }
        }
        PrefRow {
            label: qsTr("When opening another file")
            caption: qsTr("Action taken when another file is sent to the running window")
            keywords: "single instance replace append enqueue playlist"
            PopUpButton {
                width: Metrics.settingsControlWidth
                enabled: page.prefs ? page.prefs.singleInstance : true
                label: qsTr("When opening another file")
                model: [
                    { value: "replace", label: qsTr("Play immediately") },
                    { value: "append", label: qsTr("Add to playlist") }
                ]
                currentValue: page.prefs ? page.prefs.singleInstanceAction : "replace"
                onActivated: value => { if (page.prefs) page.prefs.singleInstanceAction = value }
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

    PrefSection {
        id: updatesSection
        title: qsTr("Updates")
        readonly property bool hasUpdater: typeof Updater !== "undefined"
        readonly property string installedVersion: hasUpdater && Updater.currentVersion
                                                   ? Updater.currentVersion
                                                   : (typeof AppInfo !== "undefined" ? AppInfo.version : "")

        PrefRow {
            label: qsTr("Lumina %1").arg(updatesSection.installedVersion ? "v" + updatesSection.installedVersion : "")
            caption: {
                if (!updatesSection.hasUpdater)
                    return qsTr("Update checker is unavailable in preview mode")
                if (Updater.status === "checking")
                    return qsTr("Checking GitHub Releases for updates…")
                if (Updater.status === "updateAvailable")
                    return Updater.isPrerelease
                           ? qsTr("Lumina v%1 (pre-release) is available on GitHub.").arg(Updater.latestVersion)
                           : qsTr("Lumina v%1 is available on GitHub.").arg(Updater.latestVersion)
                if (Updater.status === "upToDate")
                    return qsTr("You are on the latest version (v%1).").arg(Updater.latestVersion || updatesSection.installedVersion)
                if (Updater.status === "error")
                    return Updater.errorMessage
                return qsTr("Check GitHub Releases for a newer installer or portable build")
            }
            keywords: "update check version release github upgrade"

            RowLayout {
                spacing: Metrics.space2
                PushButton {
                    visible: updatesSection.hasUpdater && Updater.status === "updateAvailable"
                    tone: "accent"
                    text: qsTr("Download…")
                    onClicked: {
                        if (updatesSection.hasUpdater)
                            Qt.openUrlExternally(Updater.latestUrl)
                    }
                }
                PushButton {
                    text: (updatesSection.hasUpdater && Updater.checking) ? qsTr("Checking…") : qsTr("Check for updates")
                    enabled: updatesSection.hasUpdater && !Updater.checking
                    onClicked: {
                        if (updatesSection.hasUpdater)
                            Updater.checkForUpdates()
                    }
                }
            }
        }
    }
}
