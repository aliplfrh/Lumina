import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"
import "../settings"

Controls.ApplicationWindow {
    id: window
    width: Metrics.settingsWidth
    height: Metrics.settingsHeight
    minimumWidth: 720
    minimumHeight: 420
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
    /* Page to show first; accepts an index or a page key ("utilities"). */
    property var initialTab: 0
    property int currentPage: typeof initialTab === "number" ? initialTab : Math.max(0, pageKeys.indexOf(initialTab))
    readonly property var prefs: typeof Prefs !== "undefined" ? Prefs : null

    readonly property var pages: [
        { key: "general", title: qsTr("General"), glyph: "settings" },
        { key: "interface", title: qsTr("Interface"), glyph: "layout" },
        { key: "video", title: qsTr("Video"), glyph: "video" },
        { key: "audio", title: qsTr("Audio"), glyph: "audio" },
        { key: "subtitles", title: qsTr("Subtitles"), glyph: "subtitles" },
        { key: "network", title: qsTr("Network"), glyph: "globe" },
        { key: "controls", title: qsTr("Controls"), glyph: "mouse" },
        { key: "keys", title: qsTr("Key bindings"), glyph: "keyboard" },
        { key: "advanced", title: qsTr("Advanced"), glyph: "sliders" },
        { key: "utilities", title: qsTr("Utilities"), glyph: "wrench" }
    ]
    readonly property var pageKeys: pages.map(p => p.key)
    readonly property string filter: sidebar.searchText.trim().toLowerCase()
    property var matchCounts: []

    function showPage(key) {
        sidebar.searchText = ""
        const index = pageKeys.indexOf(key)
        if (index >= 0)
            currentPage = index
        if (key === "utilities") {
            utilities.contentItem.contentY = 0
            utilities.refreshTick++
        }
        show()
        raise()
        requestActivate()
    }

    function refreshMatches() {
        if (filter === "") {
            matchCounts = []
            return
        }
        const counts = []
        for (let i = 0; i < stack.children.length; ++i) {
            const page = stack.children[i]
            counts.push(page.matchCount ? page.matchCount() : 0)
        }
        matchCounts = counts
        if (!counts[currentPage]) {
            const firstHit = counts.findIndex(n => n > 0)
            if (firstHit >= 0)
                currentPage = firstHit
        }
    }
    onFilterChanged: Qt.callLater(refreshMatches)

    Shortcut {
        sequence: "Ctrl+F"
        onActivated: sidebar.focusSearch()
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: Metrics.settingsSidebarWidth
            Layout.fillHeight: true
            color: Theme.bgSidebar

            PrefSidebar {
                id: sidebar
                anchors.fill: parent
                anchors.margins: Metrics.space3
                pages: window.pages
                currentIndex: window.currentPage
                matchCounts: window.matchCounts
                onActivated: index => window.currentPage = index
            }
        }

        Rectangle {
            Layout.preferredWidth: Metrics.hairline
            Layout.fillHeight: true
            color: Theme.separator
        }

        StackLayout {
            id: stack
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: window.currentPage

            GeneralPage {
                prefs: window.prefs
                filter: window.filter
                onDefaultAppsRequested: window.showPage("utilities")
            }
            InterfacePage { prefs: window.prefs; filter: window.filter }
            VideoPage { prefs: window.prefs; filter: window.filter }
            AudioPage { prefs: window.prefs; filter: window.filter }
            SubtitlesPage { prefs: window.prefs; filter: window.filter }
            NetworkPage { prefs: window.prefs; filter: window.filter }
            ControlsPage { prefs: window.prefs; filter: window.filter }
            KeyBindingsPage { prefs: window.prefs; filter: window.filter }
            AdvancedPage { prefs: window.prefs; filter: window.filter }
            UtilitiesPage {
                id: utilities
                prefs: window.prefs
                filter: window.filter
                onRestoreDefaultsRequested: restoreDialog.open()
                onClearPositionsRequested: clearDialog.open()
            }
        }
    }

    ConfirmDialog {
        id: restoreDialog
        titleText: qsTr("Restore all settings?")
        message: qsTr("Every preference goes back to its default value. This cannot be undone.")
        confirmText: qsTr("Restore defaults")
        onConfirmed: {
            if (window.prefs)
                window.prefs.resetAll()
        }
    }

    ConfirmDialog {
        id: clearDialog
        titleText: qsTr("Clear saved positions?")
        message: qsTr("Files will start from the beginning the next time you open them.")
        confirmText: qsTr("Clear")
        onConfirmed: {
            if (typeof Player !== "undefined" && Player.clearWatchLater)
                Player.clearWatchLater()
        }
    }
}
