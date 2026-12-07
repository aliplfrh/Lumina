import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    signal restoreDefaultsRequested()
    signal clearPositionsRequested()
    title: qsTr("Utilities")

    readonly property bool hasFileTypes: typeof FileTypes !== "undefined"
    property int refreshTick: 0
    readonly property var allTypes: { refreshTick; return hasFileTypes ? FileTypes.extensionsList() : [] }
    readonly property var pendingTypes: { refreshTick; return hasFileTypes ? FileTypes.pendingExtensions() : [] }
    readonly property bool registered: { refreshTick; return hasFileTypes && FileTypes.isRegistered() }
    readonly property int ownedCount: allTypes.length - pendingTypes.length
    property bool showTypes: false

    // Windows Settings changes defaults outside the app; re-read on return.
    Connections {
        target: Controls.ApplicationWindow.window
        function onActiveChanged() { page.refreshTick++ }
    }

    PrefSection {
        title: qsTr("Default application")

        PrefRow {
            label: page.registered
                   ? qsTr("Lumina opens %1 of %2 file types").arg(page.ownedCount).arg(page.allTypes.length)
                   : qsTr("Lumina is not registered with Windows")
            caption: page.pendingTypes.length > 0
                     ? qsTr("Windows only lets you change defaults in its own Settings. Choose Lumina there once and every listed type follows.")
                     : qsTr("Double-clicking any supported file plays it in Lumina.")
            keywords: "default app association file type open with"
            PushButton {
                tone: page.pendingTypes.length > 0 ? "accent" : "normal"
                text: qsTr("Open Windows Settings")
                enabled: page.hasFileTypes
                onClicked: FileTypes.openDefaultAppsPage()
            }
        }

        PrefRow {
            label: qsTr("File types")
            caption: page.pendingTypes.length > 0
                     ? qsTr("%1 still open with another app").arg(page.pendingTypes.length)
                     : qsTr("All supported types open in Lumina")
            keywords: "extensions formats mkv mp4 mp3 flac"
            PushButton {
                text: page.showTypes ? qsTr("Hide") : qsTr("Show all %1").arg(page.allTypes.length)
                glyph: page.showTypes ? "chevron-down" : "chevron-right"
                onClicked: page.showTypes = !page.showTypes
            }
            belowVisible: page.showTypes
            below: [
                Column {
                    width: parent ? parent.width : 0
                    spacing: Metrics.space3
                    Row {
                        spacing: Metrics.space4
                        Repeater {
                            model: [
                                { text: qsTr("Opens in Lumina"), color: Theme.accent },
                                { text: qsTr("Opens in another app"), color: Theme.warning }
                            ]
                            delegate: Row {
                                required property var modelData
                                spacing: Metrics.space1 + 2
                                Rectangle {
                                    width: 8; height: 8; radius: 4
                                    color: modelData.color
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: modelData.text
                                    color: Theme.textTertiary
                                    font.pixelSize: Metrics.fontSmall
                                }
                            }
                        }
                    }
                    Flow {
                        width: parent.width
                        spacing: Metrics.space1 + 2
                        Repeater {
                            model: page.allTypes
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool pending: page.pendingTypes.indexOf(modelData) >= 0
                                width: chipRow.implicitWidth + Metrics.space2 * 2
                                height: 22
                                radius: Metrics.radiusChip
                                color: pending ? Theme.warningBg : Theme.bgControl
                                border.width: Metrics.hairline
                                border.color: pending ? Theme.warningStroke : Theme.stroke
                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: Metrics.space1
                                    Rectangle {
                                        width: 6; height: 6; radius: 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: parent.parent.pending ? Theme.warning : Theme.accent
                                    }
                                    Text {
                                        text: modelData
                                        color: Theme.textPrimary
                                        font.pixelSize: Metrics.fontSmall
                                    }
                                }
                            }
                        }
                    }
                }
            ]
        }

        PrefRow {
            label: qsTr("Repair registration")
            caption: qsTr("Adds Lumina back to every Open with list, for example after another player removed it")
            keywords: "register unregister repair open with"
            PushButton {
                text: qsTr("Repair")
                enabled: page.hasFileTypes
                onClicked: { FileTypes.registerDefaultsNow(); page.refreshTick++ }
            }
        }
    }

    PrefSection {
        title: qsTr("Playback history")
        PrefRow {
            label: qsTr("Saved playback positions")
            caption: qsTr("Used to resume files where you stopped")
            keywords: "resume watch later clear forget history"
            PushButton {
                text: qsTr("Clear…")
                onClicked: page.clearPositionsRequested()
            }
        }
    }

    PrefSection {
        title: qsTr("Reset")
        PrefRow {
            label: qsTr("Restore all settings")
            caption: qsTr("Every preference returns to its default. File associations are not changed.")
            keywords: "reset defaults restore factory"
            PushButton {
                tone: "danger"
                text: qsTr("Restore defaults…")
                onClicked: page.restoreDefaultsRequested()
            }
        }
    }
}
