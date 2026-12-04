import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Qt.labs.settings
import ".."
import "../components"
import "../panels"

Controls.ApplicationWindow {
    id: window
    width: Metrics.settingsWidth
    height: 620
    minimumWidth: width
    maximumWidth: width
    visible: false
    color: Theme.bgWindowSecondary
    title: qsTr("Settings")
    font.family: Metrics.fontFamily
    palette.window: Theme.bgWindowSecondary
    palette.windowText: Theme.textPrimary
    palette.text: Theme.textPrimary
    palette.buttonText: Theme.textPrimary
    palette.highlight: Theme.accent

    property var mainWindow: null
    property string filter: ""
    property int initialTab: 0

    Settings {
        id: uiSettings
        property bool launchWelcome: true
        property string afterPlayback: "continue"
        property string resumeBehavior: "always"
        property bool singleInstance: true
        property string screenshotFolder: ""
        property string screenshotFormat: "png"
        property bool useDark: true
        property string oscPosition: "bottom"
        property int autoHideSeconds: 3
        property bool showRemaining: false
        property string titleBarMode: "overlay"
        property bool reduceEffects: false
        property bool blurBackground: true
        property string hwdec: "auto-safe"
        property int arrowSeek: 5
        property int shiftSeek: 1
        property real speedStep: 0.25
        property bool pauseOnOpen: false
        property bool autoLoadSiblings: true
        property bool autoLoadSubtitles: true
        property string subtitleFont: ""
        property int subtitleSize: 42
        property color subtitleColor: "#FFFFFF"
        property color subtitleBorder: "#000000"
        property real subtitlePosition: 50
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Metrics.space4
        spacing: Metrics.space4

        ColumnLayout {
            Layout.preferredWidth: Metrics.settingsSidebarWidth
            Layout.minimumWidth: Metrics.settingsSidebarWidth
            Layout.maximumWidth: Metrics.settingsSidebarWidth
            Layout.fillHeight: true
            spacing: Metrics.space2
            SearchField {
                Layout.fillWidth: true
                Layout.preferredHeight: Metrics.hitMedium
                label: qsTr("Search settings")
                onTextChanged: window.filter = text.toLowerCase()
            }
            SidebarList {
                id: tabList
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: [
                    qsTr("General"), qsTr("Interface"), qsTr("Playback"), qsTr("Subtitles"),
                    qsTr("Default apps"), qsTr("Controls"), qsTr("Key bindings"), qsTr("Network"),
                    qsTr("Advanced"), qsTr("Utilities")
                ]
                currentIndex: window.initialTab
                onSelected: {}
            }
            Controls.Button {
                Layout.fillWidth: true
                Layout.preferredHeight: Metrics.hitMedium
                text: qsTr("Reset this tab")
                flat: true
                onClicked: {
                    // v1 resets the currently visible tab's known values.
                    if (tabList.currentIndex === 0) {
                        uiSettings.launchWelcome = true
                        uiSettings.afterPlayback = "continue"
                        uiSettings.resumeBehavior = "always"
                    } else if (tabList.currentIndex === 1) {
                        uiSettings.oscPosition = "bottom"
                        uiSettings.autoHideSeconds = 3
                        uiSettings.showRemaining = false
                        uiSettings.reduceEffects = false
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Metrics.radiusPanel
            color: Theme.bgPanel
            border.width: Metrics.hairline
            border.color: Theme.stroke

            Flickable {
                anchors.fill: parent
                anchors.margins: Metrics.space4
                contentHeight: generalPane.implicitHeight + interfacePane.implicitHeight
                               + playbackPane.implicitHeight + subtitlePane.implicitHeight
                               + defaultAppsPane.implicitHeight + Metrics.space8
                clip: true

                ColumnLayout {
                    width: parent.width
                    spacing: Metrics.space3

                    ColumnLayout {
                        id: generalPane
                        visible: tabList.currentIndex === 0
                        width: parent.width
                        spacing: Metrics.space2
                        SectionHeader { title: qsTr("General") }
                        FormRow {
                            label: qsTr("On launch")
                            caption: qsTr("What the app shows when no file is open")
                            SegmentedControl {
                                width: 220
                                model: [qsTr("Welcome"), qsTr("Player")]
                                currentIndex: uiSettings.launchWelcome ? 0 : 1
                                onActivated: uiSettings.launchWelcome = index === 0
                            }
                        }
                        FormRow {
                            label: qsTr("After playback")
                            PopUpButton {
                                width: 220
                                text: uiSettings.afterPlayback
                                model: ["continue", "stop", "loop", "quit"]
                                onSelected: uiSettings.afterPlayback = model[index]
                            }
                        }
                        FormRow {
                            label: qsTr("Resume behavior")
                            PopUpButton {
                                width: 220
                                text: uiSettings.resumeBehavior
                                model: ["always", "ask", "never"]
                                onSelected: uiSettings.resumeBehavior = model[index]
                            }
                        }
                        FormRow {
                            label: qsTr("Single instance")
                            Switch { text: ""; checked: uiSettings.singleInstance; onToggled: uiSettings.singleInstance = checked }
                        }
                        FormRow {
                            label: qsTr("Screenshot folder")
                            Controls.TextField {
                                text: uiSettings.screenshotFolder
                                color: Theme.textPrimary
                                font.pixelSize: Metrics.fontSmall
                                background: Rectangle { radius: Metrics.radiusControl; color: Theme.bgControl; border.width: Metrics.hairline; border.color: Theme.stroke }
                                onTextChanged: uiSettings.screenshotFolder = text
                            }
                        }
                    }

                    ColumnLayout {
                        id: interfacePane
                        visible: tabList.currentIndex === 1
                        width: parent.width
                        spacing: Metrics.space2
                        SectionHeader { title: qsTr("Interface") }
                        FormRow {
                            label: qsTr("Appearance")
                            SegmentedControl {
                                width: 220
                                model: [qsTr("Dark"), qsTr("Follow system")]
                                currentIndex: uiSettings.useDark ? 0 : 1
                                onActivated: uiSettings.useDark = index === 0
                            }
                        }
                        FormRow {
                            label: qsTr("OSC position")
                            PopUpButton {
                                width: 220
                                text: uiSettings.oscPosition
                                model: ["bottom", "top", "docked"]
                                onSelected: uiSettings.oscPosition = model[index]
                            }
                        }
                        FormRow {
                            label: qsTr("Auto-hide after seconds")
                            Stepper {
                                value: uiSettings.autoHideSeconds
                                from: 1
                                to: 10
                                decimals: 0
                                suffix: " s"
                                onChanged: uiSettings.autoHideSeconds = value
                            }
                        }
                        FormRow {
                            label: qsTr("Show remaining time")
                            Switch { text: ""; checked: uiSettings.showRemaining; onToggled: uiSettings.showRemaining = checked }
                        }
                        FormRow {
                            label: qsTr("Blur background")
                            Switch { text: ""; checked: uiSettings.blurBackground; onToggled: uiSettings.blurBackground = checked }
                        }
                        FormRow {
                            label: qsTr("Reduce effects")
                            caption: qsTr("Replaces blur with flat panels and disables animation")
                            Switch { text: ""; checked: uiSettings.reduceEffects; onToggled: uiSettings.reduceEffects = checked }
                        }
                    }

                    ColumnLayout {
                        id: playbackPane
                        visible: tabList.currentIndex === 2
                        width: parent.width
                        spacing: Metrics.space2
                        SectionHeader { title: qsTr("Playback") }
                        FormRow {
                            label: qsTr("Hardware decoding")
                            PopUpButton {
                                width: 220
                                text: uiSettings.hwdec
                                model: ["auto-safe", "d3d11va", "d3d11va-copy", "no"]
                                onSelected: uiSettings.hwdec = model[index]
                            }
                        }
                        FormRow {
                            label: qsTr("Arrow key seek")
                            Stepper { value: uiSettings.arrowSeek; from: 1; to: 60; decimals: 0; suffix: " s"; onChanged: uiSettings.arrowSeek = value }
                        }
                        FormRow {
                            label: qsTr("Shift+arrow seek")
                            Stepper { value: uiSettings.shiftSeek; from: 1; to: 60; decimals: 0; suffix: " s"; onChanged: uiSettings.shiftSeek = value }
                        }
                        FormRow {
                            label: qsTr("Speed step")
                            Stepper { value: uiSettings.speedStep; from: 0.05; to: 1; step: 0.05; decimals: 2; suffix: "×"; onChanged: uiSettings.speedStep = value }
                        }
                        FormRow {
                            label: qsTr("Pause when opened")
                            Switch { text: ""; checked: uiSettings.pauseOnOpen; onToggled: uiSettings.pauseOnOpen = checked }
                        }
                        FormRow {
                            label: qsTr("Auto-load sibling files")
                            Switch { text: ""; checked: uiSettings.autoLoadSiblings; onToggled: uiSettings.autoLoadSiblings = checked }
                        }
                    }

                    ColumnLayout {
                        id: subtitlePane
                        visible: tabList.currentIndex === 3
                        width: parent.width
                        spacing: Metrics.space2
                        SectionHeader { title: qsTr("Subtitles") }
                        FormRow {
                            label: qsTr("Auto-load subtitles")
                            Switch { text: ""; checked: uiSettings.autoLoadSubtitles; onToggled: uiSettings.autoLoadSubtitles = checked }
                        }
                        FormRow {
                            label: qsTr("Default font")
                            FontPicker {
                                onCurrentTextChanged: uiSettings.subtitleFont = currentText
                            }
                        }
                        FormRow {
                            label: qsTr("Text size")
                            Stepper { value: uiSettings.subtitleSize; from: 12; to: 96; decimals: 0; suffix: " px"; onChanged: uiSettings.subtitleSize = value }
                        }
                        FormRow {
                            label: qsTr("Text colour")
                            ColorWell { value: uiSettings.subtitleColor; label: qsTr("Text colour"); onColorChanged: uiSettings.subtitleColor = value }
                        }
                        FormRow {
                            label: qsTr("Border colour")
                            ColorWell { value: uiSettings.subtitleBorder; label: qsTr("Border colour"); onColorChanged: uiSettings.subtitleBorder = value }
                        }
                        FormRow {
                            label: qsTr("Position")
                            Stepper { value: uiSettings.subtitlePosition; from: 0; to: 100; decimals: 0; suffix: "%"; onChanged: uiSettings.subtitlePosition = value }
                        }
                    }

                    ColumnLayout {
                        id: defaultAppsPane
                        visible: tabList.currentIndex === 4
                        width: parent.width
                        spacing: Metrics.space2
                        DefaultAppsPanel {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 560
                        }
                    }

                    EmptyState {
                        visible: tabList.currentIndex >= 5
                        Layout.fillWidth: true
                        glyph: "settings"
                        title: qsTr("More settings coming next")
                        message: qsTr("Controls, keys, network, advanced and utilities tabs are still being wired up.")
                    }
                }
            }
        }
    }
}
