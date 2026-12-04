import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "qrc:/qml" as Tokens
import "qrc:/qml/components" as L

/* U0 component gallery: every reusable control in each visual state. */
Controls.ApplicationWindow {
    id: gallery
    title: "Lumina UI — component gallery"
    width: 1100
    height: 900
    minimumWidth: 700
    minimumHeight: 500
    visible: true
    color: Tokens.Theme.bgWindowSecondary
    palette.window: Tokens.Theme.bgWindowSecondary
    palette.windowText: Tokens.Theme.textPrimary
    palette.buttonText: Tokens.Theme.textPrimary
    palette.text: Tokens.Theme.textPrimary
    palette.highlight: Tokens.Theme.accent

    Flickable {
        anchors.fill: parent
        anchors.margins: Tokens.Metrics.space6
        contentHeight: content.implicitHeight + Tokens.Metrics.space8
        clip: true

        ColumnLayout {
            id: content
            width: gallery.width - Tokens.Metrics.space8
            spacing: Tokens.Metrics.space4

            Text {
                text: "LUMINA UI — COMPONENT GALLERY"
                color: Tokens.Theme.textPrimary
                font.pixelSize: Tokens.Metrics.fontTitle
                font.weight: Font.DemiBold
            }
            Text {
                text: "Dark tokens · Segoe UI Variable · 4 px base · all states interactive"
                color: Tokens.Theme.textTertiary
                font.pixelSize: Tokens.Metrics.fontSmall
                Layout.bottomMargin: Tokens.Metrics.space2
            }

            L.SectionHeader { title: "IconButton" }
            RowLayout {
                spacing: Tokens.Metrics.space3
                L.IconButton { glyph: "play"; label: "Normal" }
                L.IconButton { glyph: "pause"; label: "Hover preview"; forceHover: true }
                L.IconButton { glyph: "playlist"; label: "Checked"; checked: true }
                L.IconButton { glyph: "settings"; label: "Disabled"; enabled: false }
                L.IconButton { glyph: "fullscreen"; label: "Large"; glyphSize: Tokens.Metrics.iconSize24; implicitWidth: 44; implicitHeight: 44 }
            }

            L.SectionHeader { title: "ToggleButton / Switch" }
            RowLayout {
                spacing: Tokens.Metrics.space6
                L.ToggleButton { glyph: "pin"; label: "Pinned"; toggled: true }
                L.ToggleButton { glyph: "lock"; label: "Unlocked"; toggled: false }
                L.Switch { text: "On"; checked: true }
                L.Switch { text: "Off"; checked: false }
            }

            L.SectionHeader { title: "Slider / SeekSlider" }
            RowLayout {
                spacing: Tokens.Metrics.space6
                L.Slider {
                    width: 220
                    label: "Volume"
                    from: 0
                    to: 100
                    value: 64
                    defaultValue: 100
                }
                L.SeekSlider {
                    width: 320
                    chapters: [{ "time": 7 }, { "time": 18 }]
                }
            }

            L.SectionHeader { title: "SegmentedControl / PopUpButton / Stepper" }
            RowLayout {
                spacing: Tokens.Metrics.space6
                L.SegmentedControl {
                    width: 280
                    model: ["Default", "4:3", "16:9", "21:9"]
                    currentIndex: 2
                }
                L.PopUpButton {
                    text: "Hardware decoding"
                    model: ["auto-safe", "d3d11va", "no"]
                }
                L.Stepper { label: "Audio delay"; value: -0.1; step: 0.1; decimals: 1; suffix: " s" }
            }

            L.SectionHeader { title: "TabBar / SidebarList" }
            RowLayout {
                spacing: Tokens.Metrics.space6
                ColumnLayout {
                    Layout.preferredWidth: 300
                    L.TabBar {
                        Layout.fillWidth: true
                        model: [
                            { "label": "Playlist", "glyph": "playlist" },
                            { "label": "Chapters", "glyph": "chapter" },
                            { "label": "Layout", "glyph": "layout" }
                        ]
                        currentIndex: 0
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 120
                        color: Tokens.Theme.bgPanel
                        radius: Tokens.Metrics.radiusPanel
                        L.SidebarList {
                            anchors.fill: parent
                            anchors.margins: Tokens.Metrics.space1
                            model: ["globe.mp4", "city.mp4", "concert.flac"]
                            currentIndex: 0
                        }
                    }
                }
                L.EmptyState {
                    Layout.preferredWidth: 260
                    glyph: "history"
                    title: "No recent files"
                    message: "Drop a video here to begin playback."
                }
            }

            L.SectionHeader { title: "FormRow / SearchField / colour and font" }
            ColumnLayout {
                spacing: Tokens.Metrics.space2
                L.SearchField { width: 260; placeholderText: "Search settings" }
                L.FormRow {
                    label: "Accent colour"
                    caption: "Used for selection and focus"
                    L.ColorWell { value: Tokens.Theme.accent; label: "Accent colour" }
                }
                L.FormRow {
                    label: "Font family"
                    L.FontPicker { currentIndex: 0; Component.onCompleted: currentIndex = Math.max(0, indexOfValue("Segoe UI")) }
                }
                L.FormRow {
                    label: "Jump to"
                    L.KeyRecorder { binding: "Ctrl+J"; label: "Jump to shortcut" }
                }
            }

            L.SectionHeader { title: "Tooltip / Menu / Toast / Dialog" }
            RowLayout {
                spacing: Tokens.Metrics.space3
                Controls.Button {
                    id: tooltipHost
                    text: "Tooltip"
                    L.Tooltip { id: demoTooltip; text: "Tooltip after 500 ms"; parent: tooltipHost; x: 0; y: -height - Tokens.Metrics.space1 }
                    onHoveredChanged: demoTooltip.requested = hovered
                }
                Controls.Button {
                    text: "Menu"
                    onClicked: demoMenu.open()
                    L.Menu {
                        id: demoMenu
                        Controls.MenuItem { text: "Open file…" }
                        Controls.MenuItem { text: "Open URL…" }
                        Controls.MenuSeparator {}
                        Controls.MenuItem { text: "Settings"; checkable: true; checked: true }
                    }
                }
                Controls.Button {
                    text: "Toast"
                    onClicked: demoToast.open()
                    L.Toast {
                        id: demoToast
                        x: parent ? (parent.width - width) / 2 : 0
                        y: parent ? -height - Tokens.Metrics.space2 : 0
                        message: "Screenshot saved"
                        actionText: "Show in folder"
                    }
                }
                Controls.Button {
                    text: "Dialog"
                    onClicked: demoDialog.open()
                    L.Dialog {
                        id: demoDialog
                        titleText: "Could not open file"
                        message: "The file does not exist or is no longer available."
                        detailText: "mpv/file: Cannot open file 'missing.mp4': No such file or directory"
                        canRetry: true
                        canOpenLog: true
                        showDetails: true
                        anchors.centerIn: Controls.Overlay.overlay
                    }
                }
            }
        }
    }
}
