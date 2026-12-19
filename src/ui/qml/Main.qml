import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Layouts
import Lumina 1.0
import "osc"
import "components"
import "dialogs"
import "panels"
import "windows"

ApplicationWindow {
    id: window
    width: 960
    height: 600
    minimumWidth: pipMode ? ScreenHints.minimumPipWidth : ScreenHints.minimumWidth
    minimumHeight: pipMode ? ScreenHints.minimumPipHeight : Player.hasMedia ? ScreenHints.minimumHeight : 360
    visible: false
    flags: Qt.Window | Qt.FramelessWindowHint
    color: Theme.windowBg
    title: Player.title || qsTr("Lumina")
    font.family: Theme.fontFamily
    palette.window: Theme.menuBg
    palette.base: Theme.menuBg
    palette.button: "#3A3A3D"
    palette.buttonText: Theme.text
    palette.windowText: Theme.text
    palette.text: Theme.text
    palette.highlight: "#515157"
    palette.highlightedText: "#FFFFFF"

    property bool renderReady: false
    property bool blurEnabled: typeof Prefs !== "undefined" ? Prefs.blurBackground : true
    property bool keepControls: false
    property bool stayOnTop: typeof Prefs !== "undefined" ? Prefs.stayOnTop : false
    property bool controlsAwake: false
    property bool pipMode: false
    readonly property bool musicMode: musicModeWindow.visible
    property bool dockTitleBar: false
    property bool edgeToEdge: true
    property bool reduceEffects: typeof Prefs !== "undefined" ? Prefs.reduceEffects : false
    readonly property bool dockOSC: typeof Prefs !== "undefined" && Prefs.oscPosition === "docked"
    readonly property string oscPosition: typeof Prefs !== "undefined" ? Prefs.oscPosition : "bottom"
    readonly property bool dockedBarVisible: dockOSC && Player.hasMedia && !pipMode
    property string osdKind: "info"
    property string osdText: ""
    property real osdValue: -1
    property real osdMaxValue: 100
    property bool osdActive: false
    property rect savedGeometry: Qt.rect(0, 0, 960, 600)
    property rect restoredGeometry: Qt.rect(0, 0, 0, 0)
    property bool lockAspect: typeof Prefs !== "undefined" ? Prefs.lockAspect : UiSettings.lockAspect
    readonly property bool previewMode: typeof PreviewMode !== "undefined" && PreviewMode
    property int assocRefreshTick: 0
    readonly property bool defaultRegistered: { assocRefreshTick; return !Player.hasMedia && typeof FileTypes !== "undefined" && FileTypes.isRegistered() }
    readonly property int pendingDefaultCount: { assocRefreshTick; return defaultRegistered ? FileTypes.pendingExtensionCount() : 0 }
    readonly property bool showDefaultBanner: !previewMode && !smokeTest
                                              && typeof FileTypes !== "undefined"
                                              && !(typeof Prefs !== "undefined" && Prefs.defaultPromptDismissed)
                                              && (!defaultRegistered || pendingDefaultCount > 0)
    onActiveChanged: if (active && !Player.hasMedia) assocRefreshTick++
    readonly property bool chromeDocked: dockTitleBar && !fullscreen && !pipMode
    readonly property int topInset: chromeDocked ? Metrics.titleBarHeight : 0
    readonly property int chromeHeight: topInset + (dockedBarVisible ? Metrics.dockedOscHeight : 0)
    readonly property bool hasVideoSize: Player.videoWidth > 0 && Player.videoHeight > 0
    property string toastText: ""
    property string lastPath: ""
    property var chapters: typeof PreviewMode !== "undefined" && PreviewMode
        ? [{ time: 7, title: qsTr("Opening") }, { time: 18, title: qsTr("Chapter 2") }] : []
    property bool rightPanelOpen: false
    property bool leftPanelOpen: false
    property int rightPanelIndex: 0
    readonly property bool fullscreen: visibility === Window.FullScreen
    readonly property bool menuOpen: tracksMenu.opened || settingsMenu.opened
                                    || window.rightPanelOpen || window.leftPanelOpen || fileDialog.visible
                                    || subtitleDialog.visible || openUrlDialog.opened || contextMenu.opened
    readonly property bool controlsShown: SmokeTest || keepControls || controlsAwake
                                          || Player.paused || !Player.hasMedia
                                          || menuOpen || osc.hovered || osc.interacting
    readonly property bool chromeShown: !pipMode && (!fullscreen || controlsShown)

    function openSettings(pageKey) {
        settingsWindow.showPage(pageKey || "general")
    }

    function activatePlayer() {
        const playerWindow = musicMode ? musicModeWindow : window
        if (playerWindow.visibility === Window.Minimized)
            playerWindow.showNormal()
        playerWindow.raise()
        playerWindow.requestActivate()
    }

    function setMusicMode(enabled) {
        if (enabled === musicMode)
            return
        // Keep the existing decoder and renderer. Show the destination before
        // hiding the other window, including when leaving the compact player.
        if (enabled) {
            if (pipMode) togglePip()
            if (fullscreen) showNormal()
            pendingFit = false
            fitWatch.stop()
            resizeAnim.cancel()
            musicModeWindow.showNormal()
            window.hide()
        } else {
            window.show()
            musicModeWindow.hide()
            revealControls()
        }
        activatePlayer()
    }

    function mediaLoaded() {
        if (Player.audioOnly) {
            if (Prefs.autoMusicMode)
                setMusicMode(true)
        } else if (musicMode) {
            setMusicMode(false)
            pendingFit = true
        }
    }

    Connections {
        target: Prefs
        function onAutoMusicModeChanged() {
            if (Player.audioOnly)
                window.setMusicMode(Prefs.autoMusicMode)
        }
    }

    function revealControls() {
        controlsAwake = true
        autoHide.restart()
    }

    // --- Window sizing (UI-PRD S1) ------------------------------------------
    property bool pendingFit: false

    function screenWorkArea() {
        const rect = Chrome.workArea(window)
        return rect && rect.width > 0 && rect.height > 0 ? rect : Qt.rect(0, 0, 1920, 1040)
    }

    function applyWindowGeometry(targetWidth, targetHeight, area) {
        const bounds = area || screenWorkArea()
        const w = Math.max(ScreenHints.minimumWidth, Math.round(targetWidth))
        const h = Math.max(ScreenHints.minimumHeight + chromeHeight, Math.round(targetHeight))
        const targetX = Math.round(bounds.x + (bounds.width - w) / 2)
        const targetY = Math.round(bounds.y + (bounds.height - h) / 2)
        const animPref = typeof Prefs !== "undefined" ? Prefs.animateWindowResize : UiSettings.animateWindowResize
        const animated = animPref && !reduceEffects && !smokeTest
        if (animated) {
            resizeAnim.start(Qt.rect(x, y, width, height), Qt.rect(targetX, targetY, w, h))
        } else {
            width = w
            height = h
            x = targetX
            y = targetY
        }
    }

    /* Opens at the video's native size scaled to fit 80% of the work area.
       "keep" leaves the current size alone; "screen" fills the area budget. */
    function fitWindowToVideo() {
        if (pipMode || fullscreen)
            return
        const resizeMode = typeof Prefs !== "undefined" ? Prefs.resizeOnOpen : UiSettings.resizeOnOpen
        if (resizeMode === "keep")
            return
        const area = screenWorkArea()
        if (resizeMode === "screen") {
            const w = Math.max(ScreenHints.minimumWidth,
                               Math.round(area.width * UiSettings.fitRatio))
            const h = Math.max(ScreenHints.minimumHeight + chromeHeight,
                               Math.round(area.height * UiSettings.fitRatio))
            applyWindowGeometry(w, h, area)
            return
        }
        if (!hasVideoSize)
            return
        const size = ScreenHints.windowSizeFor(Player.videoWidth, Player.videoHeight,
                                               area.width, area.height,
                                               chromeHeight, UiSettings.fitRatio)
        applyWindowGeometry(size.width, size.height, area)
    }

    /* Video > Window Size presets. factor <= 0 means Fit screen. */
    function applySizePreset(factor) {
        if (pipMode || fullscreen)
            return
        const area = screenWorkArea()
        if (factor <= 0) {
            const w = Math.round(area.width * UiSettings.fitRatio)
            const h = Math.round(area.height * UiSettings.fitRatio)
            applyWindowGeometry(w, h, area)
            return
        }
        const vw = hasVideoSize ? Player.videoWidth : 960
        const vh = hasVideoSize ? Player.videoHeight : 540
        const size = ScreenHints.scaledSize(vw, vh, factor)
        applyWindowGeometry(size.width, size.height + chromeHeight, null)
    }

    function syncAspectLock() {
        if (previewMode) {
            Chrome.setAspectLock(false, 0, 0, 0)
            return
        }
        Chrome.setAspectLock(lockAspect && !pipMode,
                             hasVideoSize ? Player.videoWidth : 0,
                             hasVideoSize ? Player.videoHeight : 0,
                             chromeHeight)
    }
    onLockAspectChanged: syncAspectLock()
    onChromeHeightChanged: syncAspectLock()
    Component.onCompleted: syncAspectLock()

    Connections {
        target: Player
        function onVideoSizeChanged() {
            window.syncAspectLock()
            if (window.pendingFit && window.hasVideoSize && !Player.audioOnly) {
                window.pendingFit = false
                fitWatch.stop()
                window.fitWindowToVideo()
            }
        }
        function onHasMediaChanged() {
            if (Player.hasMedia)
                window.controlsAwake = false
            else if (window.musicMode)
                window.setMusicMode(false)
        }
        function onErrorChanged() {
            if (Player.error && window.musicMode) window.setMusicMode(false)
        }
    }

    /* The fit-on-open wait: dwidth/dheight arrive asynchronously after load and
       may not change at all when the next file has the same shape, so poll for
       a short while instead of relying on the size signal alone. */
    Timer {
        id: fitWatch
        interval: 120
        repeat: true
        property int attempts: 0
        onTriggered: {
            attempts += 1
            if (window.hasVideoSize || attempts >= 12) {
                window.pendingFit = false
                stop()
                window.fitWindowToVideo()
            }
        }
    }
    onPendingFitChanged: {
        if (pendingFit) {
            fitWatch.attempts = 0
            fitWatch.restart()
        }
    }

    /* Animated resize on open. Width and height animate together so the video
       never stretches mid-animation; no timer may block input (UI-PRD 2.6). */
    QtObject {
        id: resizeAnim
        property real progress: 1
        property rect fromRect: Qt.rect(0, 0, 0, 0)
        property rect toRect: Qt.rect(0, 0, 0, 0)
        onProgressChanged: applyFrame(progress)
        function applyFrame(t) {
            if (toRect.width <= 0)
                return
            window.width = Math.round(fromRect.width + (toRect.width - fromRect.width) * t)
            window.height = Math.round(fromRect.height + (toRect.height - fromRect.height) * t)
            window.x = Math.round(fromRect.x + (toRect.x - fromRect.x) * t)
            window.y = Math.round(fromRect.y + (toRect.y - fromRect.y) * t)
        }
        function start(from, to) {
            fromRect = from
            toRect = to
            progress = 0
            anim.restart()
            applyFrame(0)
        }
        function cancel() { anim.stop() }
    }
    NumberAnimation {
        id: anim
        target: resizeAnim
        property: "progress"
        from: 0
        to: 1
        duration: Metrics.windowResizeMs
        easing.type: Easing.OutCubic
    }

    property bool smokeTest: typeof SmokeTest !== "undefined" && SmokeTest

    function toggleFullscreen() {
        if (pipMode) togglePip()
        if (fullscreen) showNormal()
        else showFullScreen()
        revealControls()
    }
    function togglePip() {
        if (!pipMode) {
            if (fullscreen) showNormal()
            savedGeometry = Qt.rect(x, y, width, height)
            pipMode = true
            const area = screenWorkArea()
            const pip = ScreenHints.pipSize(Player.videoWidth, Player.videoHeight,
                                            area.width, area.height)
            width = pip.width
            height = pip.height
        } else {
            pipMode = false
            width = savedGeometry.width
            height = savedGeometry.height
            x = savedGeometry.x
            y = savedGeometry.y
        }
        Chrome.setAlwaysOnTop(pipMode || stayOnTop)
        syncAspectLock()
        revealControls()
    }
    function showRightPanel(index) {
        if (window.rightPanelOpen && window.rightPanelIndex === index)
            window.rightPanelOpen = false
        else {
            window.rightPanelIndex = index
            window.rightPanelOpen = true
        }
        window.revealControls()
    }
    function openMedia(urls) {
        if (urls.length && !/\.(srt|ass|ssa|vtt|sub)$/i.test(urls[0].toString()))
            window.lastPath = urls[0].toString()
        if (urls.length === 1 && /\.(srt|ass|ssa|vtt|sub)$/i.test(urls[0].toString()) && Player.hasMedia) {
            Player.addSubtitle(urls[0].toString())
        } else {
            if (!Player.hasMedia)
                window.pendingFit = true
            Player.openFiles(urls.map(function(url) { return url.toString() }))
        }
        revealControls()
    }
    onStayOnTopChanged: Chrome.setAlwaysOnTop(pipMode || stayOnTop)

    Timer {
        id: autoHide
        interval: Math.round((typeof Prefs !== "undefined" ? Prefs.autoHideSeconds : 1.5) * 1000)
        onTriggered: window.controlsAwake = false
    }
    Timer { id: osdTimer; interval: Metrics.toastHoldMs; onTriggered: window.osdActive = false }
    Timer { id: clickTimer; interval: 220; onTriggered: Player.togglePause() }
    Connections {
        target: Player
        function onOsdRequested(kind, text, value, maxValue) {
            window.osdKind = kind
            window.osdText = text
            window.osdValue = value
            window.osdMaxValue = maxValue
            window.osdActive = true
            osdTimer.restart()
        }
    }

    VideoSurface {
        id: video
        x: 0
        y: window.topInset
        width: parent.width
        height: Math.max(1, parent.height - y - (window.dockedBarVisible ? dockedOSC.height : 0))
    }
    MouseArea {
        anchors.fill: video
        visible: Player.hasMedia
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) contextMenu.popup()
            else if (window.pipMode) window.startSystemMove()
            else if (Player.hasMedia) {
                if (typeof Prefs === "undefined" || Prefs.clickToPause)
                    clickTimer.restart()
            }
        }
        onDoubleClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                clickTimer.stop()
                if (typeof Prefs === "undefined" || Prefs.doubleClickFullscreen)
                    window.toggleFullscreen()
            }
        }
        onWheel: function(wheel) {
            const action = typeof Prefs !== "undefined" ? Prefs.scrollAction : "volume"
            const dir = wheel.angleDelta.y > 0 ? 1 : -1
            if (action === "volume") {
                const step = typeof Prefs !== "undefined" ? Prefs.volumeStep : 5
                Player.setVolume(Player.volume + dir * step)
            } else if (action === "seek") {
                const step = typeof Prefs !== "undefined" ? Prefs.arrowSeek : 5
                Player.seekRelative(dir * step)
            }
            window.revealControls()
        }
    }
    HoverHandler {
        id: windowHover
        onPointChanged: if (Player.hasMedia) window.revealControls()
        onHoveredChanged: {
            if (!hovered && Player.hasMedia && !Player.paused && !osc.interacting) {
                autoHide.stop()
                window.controlsAwake = false
            }
        }
        cursorShape: window.fullscreen && !window.controlsShown ? Qt.BlankCursor : Qt.ArrowCursor
    }
    DropArea {
        id: dropArea
        anchors.fill: parent
        onDropped: function(drop) {
            if (drop.hasUrls && window.renderReady) {
                window.openMedia(drop.urls)
                drop.acceptProposedAction()
            }
        }
    }

    WelcomeView {
        anchors.top: titleBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: !Player.hasMedia
        renderReady: window.renderReady
        draggingFile: dropArea.containsDrag
        recentFiles: typeof Prefs !== "undefined" ? Prefs.recentFiles : []
        appVersion: typeof AppInfo !== "undefined" ? AppInfo.version : ""
        showDefaultBanner: window.showDefaultBanner || window.previewMode
        onOpenFileRequested: fileDialog.open()
        onOpenUrlRequested: openUrlDialog.open()
        onOpenSettingsRequested: window.openSettings()
        onOpenRecentRequested: path => window.openMedia([path])
        onRemoveRecentRequested: path => {
            if (typeof Prefs !== "undefined")
                Prefs.removeRecentFile(path)
        }
        onClearRecentRequested: {
            if (typeof Prefs !== "undefined")
                Prefs.clearRecentFiles()
        }
        onSetDefaultRequested: {
            if (typeof FileTypes !== "undefined") {
                if (window.previewMode || !FileTypes.openDefaultAppsPage())
                    window.openSettings("utilities")
                window.assocRefreshTick++
            }
        }
        onDismissDefaultBannerRequested: {
            if (typeof Prefs !== "undefined")
                Prefs.defaultPromptDismissed = true
        }
    }

    Rectangle {
        id: titleBar
        y: 0
        width: parent.width
        height: Metrics.titleBarHeight
        color: Player.hasMedia ? Theme.bgTitleBar : "#25262b"
        opacity: window.chromeShown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: window.chromeShown ? Metrics.fadeInMs : Metrics.fadeOutMs; easing.type: Easing.OutCubic } }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Metrics.hairline
            color: Player.hasMedia ? Theme.separator : "transparent"
        }
        MouseArea {
            anchors.fill: parent
            onPressed: window.startSystemMove()
            onDoubleClicked: {
                if (window.visibility === Window.Maximized) window.showNormal()
                else window.showMaximized()
            }
        }
        Row {
            id: trafficLights
            x: 10
            height: parent.height
            spacing: 0
            HoverHandler { id: groupHover }
            Repeater {
                model: [
                    { name: qsTr("Close"), color: "#FF5F57" },
                    { name: qsTr("Minimize"), color: "#FEBC2E" },
                    { name: window.fullscreen ? qsTr("Exit Full Screen") : qsTr("Enter Full Screen"), color: "#28C840" }
                ]
                delegate: ToolButton {
                    id: light
                    required property var modelData
                    required property int index
                    width: 20
                    height: titleBar.height
                    padding: 0
                    contentItem: Item {}
                    focusPolicy: Qt.StrongFocus
                    Accessible.name: modelData.name
                    onClicked: {
                        if (index === 0) window.close()
                        else if (index === 1) window.showMinimized()
                        else window.toggleFullscreen()
                    }
                    background: Item {
                        Rectangle {
                            anchors.centerIn: parent
                            width: 12
                            height: 12
                            radius: 6
                            antialiasing: true
                            color: light.down ? Qt.darker(light.modelData.color, 1.3)
                                 : window.active || groupHover.hovered ? light.modelData.color : "#65656a"
                            border.width: light.visualFocus ? 1 : 0
                            border.color: "white"
                            Canvas {
                                anchors.fill: parent
                                opacity: groupHover.hovered || light.visualFocus ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: window.reduceEffects ? 0 : 85 } }
                                property bool restore: window.fullscreen
                                onRestoreChanged: requestPaint()
                                onPaint: {
                                    const c = getContext("2d")
                                    c.clearRect(0, 0, 12, 12)
                                    c.beginPath()
                                    c.lineWidth = 1.4
                                    c.lineCap = "round"
                                    if (light.index === 0) {
                                        c.strokeStyle = "#601510"
                                        c.moveTo(3.6,3.6); c.lineTo(8.4,8.4)
                                        c.moveTo(8.4,3.6); c.lineTo(3.6,8.4)
                                        c.stroke()
                                    } else if (light.index === 1) {
                                        c.strokeStyle = "#744100"
                                        c.moveTo(3,6); c.lineTo(9,6); c.stroke()
                                    } else {
                                        c.fillStyle = "#054d12"
                                        const a = restore ? 5.5 : 3
                                        const b = restore ? 2 : 7
                                        c.moveTo(a,a); c.lineTo(a,b); c.lineTo(b,a)
                                        c.moveTo(12-a,12-a); c.lineTo(12-a,12-b); c.lineTo(12-b,12-a)
                                        c.fill()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        FileIcon {
            id: fileIcon
            x: 85
            anchors.verticalCenter: parent.verticalCenter
            iconSize: 16
            fileName: Player.title
            visible: Player.hasMedia
        }
        Text {
            anchors.left: fileIcon.visible ? fileIcon.right : trafficLights.right
            anchors.leftMargin: 6
            anchors.right: titleOpen.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: Player.title || qsTr("Lumina")
            visible: Player.hasMedia
            color: Theme.titleText
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideMiddle
        }
        ToolButton {
            id: titleOpen
            anchors.right: parent.right
            anchors.rightMargin: 12
            height: parent.height
            visible: Player.hasMedia
            text: qsTr("Open…")
            font.pixelSize: 11
            opacity: hovered || visualFocus ? 1 : 0.65
            onClicked: fileDialog.open()
            Accessible.name: qsTr("Open a video")
            background: Item {}
        }
    }

    property Component playlistPanel: Component { PlaylistPanel { mainWindow: window } }
    property Component quickSettingsPanel: Component { QuickSettingsPanel { mainWindow: window } }
    property Component layoutPanel: Component { LayoutPanel { mainWindow: window } }
    property Component pluginsPanel: Component { PluginsPanel { } }

    Sidebar {
        id: rightSidebar
        edge: "right"
        opened: window.rightPanelOpen
        currentIndex: window.rightPanelIndex
        height: Math.max(0, window.height - y
                         - (window.dockedBarVisible
                            ? dockedOSC.height
                            : (!window.dockOSC && window.controlsShown && !window.pipMode
                               ? Metrics.oscHeight + Metrics.oscBottomMargin : 0)))
        onCurrentIndexChanged: window.rightPanelIndex = currentIndex
        mainWindow: window
        tabs: [
            { label: qsTr("Playlist"), glyph: "playlist", panel: window.playlistPanel },
            { label: qsTr("Playback"), glyph: "settings", panel: window.quickSettingsPanel },
            { label: qsTr("Layout"), glyph: "layout", panel: window.layoutPanel },
            { label: qsTr("Plugins"), glyph: "plugin", panel: window.pluginsPanel }
        ]
        onCloseRequested: window.rightPanelOpen = false
    }
    Sidebar {
        id: leftSidebar
        edge: "left"
        opened: window.leftPanelOpen
        height: Math.max(0, window.height - y
                         - (window.dockedBarVisible
                            ? dockedOSC.height
                            : (!window.dockOSC && window.controlsShown && !window.pipMode
                               ? Metrics.oscHeight + Metrics.oscBottomMargin : 0)))
        mainWindow: window
        tabs: [
            { label: qsTr("Playlist"), glyph: "playlist", panel: window.playlistPanel },
            { label: qsTr("Layout"), glyph: "layout", panel: window.layoutPanel }
        ]
        onCloseRequested: window.leftPanelOpen = false
    }

    FloatingOSC {
        id: osc
        videoSource: video
        width: Math.min(Metrics.oscMaxWidth, Math.max(Metrics.oscMinWidth, window.width * Metrics.oscWidthRatio))
        anchors.horizontalCenter: parent.horizontalCenter
        y: window.oscPosition === "top"
           ? Metrics.titleBarHeight + Metrics.oscTopMargin
           : window.height - height - Math.min(Metrics.oscBottomMargin, window.height * 0.16)
        blurEnabled: window.blurEnabled && !window.reduceEffects
        fullscreen: window.fullscreen
        showRemaining: typeof Prefs !== "undefined" ? Prefs.showRemaining : false
        opacity: window.controlsShown && Player.hasMedia && !window.pipMode && !window.dockOSC ? 1 : 0
        visible: opacity > 0
        enabled: opacity > 0.1
        Behavior on opacity { NumberAnimation { duration: window.controlsShown ? Metrics.fadeInMs : Metrics.fadeOutMs; easing.type: Easing.OutCubic } }
        onFullscreenRequested: window.toggleFullscreen()
        onPipRequested: window.togglePip()
        onTracksRequested: tracksMenu.open()
        onPlaylistRequested: window.showRightPanel(0)
        onSettingsRequested: window.openSettings()
        onHoveredChanged: {
            if (!hovered && !interacting && Player.hasMedia && !Player.paused)
                autoHide.restart()
        }
    }
    DockedOSC {
        id: dockedOSC
        x: 0
        y: window.height - height
        width: window.width
        fullscreen: window.fullscreen
        showRemaining: typeof Prefs !== "undefined" ? Prefs.showRemaining : false
        visible: window.dockedBarVisible
        enabled: visible
        onFullscreenRequested: window.toggleFullscreen()
        onPipRequested: window.togglePip()
        onTracksRequested: tracksMenu.open()
        onPlaylistRequested: window.showRightPanel(0)
        onSettingsRequested: window.openSettings()
    }

    Rectangle {
        anchors.centerIn: parent
        width: 128
        height: 42
        radius: 9
        color: "#DA202022"
        visible: window.pipMode && window.controlsShown
        Row {
            anchors.centerIn: parent
            spacing: 5
            IconButton {
                glyph: Player.paused ? "play" : "pause"
                glyphSize: 22
                label: Player.paused ? qsTr("Play") : qsTr("Pause")
                onClicked: Player.togglePause()
            }
            IconButton { glyph: "restore"; label: qsTr("Return to player"); onClicked: window.togglePip() }
            IconButton { glyph: "close"; label: qsTr("Close"); onClicked: window.close() }
        }
    }
    MouseArea {
        visible: window.pipMode
        anchors.top: parent.top
        width: parent.width
        height: 32
        onPressed: window.startSystemMove()
    }

    DarkMenu {
        id: settingsMenu
        x: Math.min(window.width - width - 12,
                    window.dockOSC ? dockedOSC.x + dockedOSC.width - width : osc.x + osc.width - width)
        y: Math.max(Metrics.titleBarHeight + 8,
                    window.dockOSC ? dockedOSC.y - height - 8 : osc.y - height - 8)
        MenuItem { text: qsTr("Open file…"); onTriggered: fileDialog.open() }
        MenuSeparator {}
        DarkMenu {
            title: qsTr("Playback speed")
            Repeater {
                model: [0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2, 3, 4]
                MenuItem {
                    required property real modelData
                    text: modelData === 1 ? qsTr("Normal (1×)") : modelData + "×"
                    checkable: true
                    checked: Math.abs(Player.speed - modelData) < 0.01
                    onTriggered: Player.setSpeed(modelData)
                }
            }
        }
        MenuItem { text: qsTr("Always on top"); checkable: true; checked: window.stayOnTop; onTriggered: window.stayOnTop = !window.stayOnTop }
        MenuItem { text: qsTr("Keep controls visible"); checkable: true; checked: window.keepControls; onTriggered: window.keepControls = !window.keepControls }
        MenuItem { text: qsTr("Blur background"); checkable: true; checked: window.blurEnabled; onTriggered: window.blurEnabled = !window.blurEnabled }
        MenuItem {
            text: qsTr("Lock aspect ratio")
            checkable: true
            checked: window.lockAspect
            onTriggered: window.lockAspect = !window.lockAspect
        }
        DarkMenu {
            title: qsTr("Window Size")
            MenuItem { text: qsTr("50%"); onTriggered: window.applySizePreset(0.5) }
            MenuItem { text: qsTr("100%"); onTriggered: window.applySizePreset(1) }
            MenuItem { text: qsTr("150%"); onTriggered: window.applySizePreset(1.5) }
            MenuItem { text: qsTr("200%"); onTriggered: window.applySizePreset(2) }
            MenuSeparator {}
            MenuItem { text: qsTr("Fit screen"); onTriggered: window.applySizePreset(0) }
            MenuItem { text: qsTr("Fit video"); onTriggered: window.fitWindowToVideo() }
        }
        MenuSeparator {}
        MenuItem { text: qsTr("Picture in picture"); onTriggered: window.togglePip() }
        MenuItem { text: qsTr("Fullscreen"); onTriggered: window.toggleFullscreen() }
        MenuItem {
            text: window.musicMode ? qsTr("Exit Music Mode") : qsTr("Enter Music Mode")
            enabled: Player.hasMedia
            onTriggered: window.setMusicMode(!window.musicMode)
        }
    }
    DarkMenu {
        id: tracksMenu
        x: Math.min(window.width - width - 12,
                    window.dockOSC ? dockedOSC.x + dockedOSC.width - width : osc.x + osc.width - width)
        y: Math.max(Metrics.titleBarHeight + 8,
                    window.dockOSC ? dockedOSC.y - height - 8 : osc.y - height - 8)
        MenuItem { text: qsTr("AUDIO & SUBTITLES"); enabled: false; font.pixelSize: 10 }
        Instantiator {
            model: Player.tracks.filter(function(track) { return track.type === "audio" || track.type === "sub" })
            delegate: MenuItem {
                required property var modelData
                text: (modelData.type === "sub" ? qsTr("Subtitle: ") : qsTr("Audio: ")) + modelData.label
                checkable: true
                checked: !!modelData.selected
                onTriggered: Player.selectTrack(modelData.type, modelData.id)
            }
            onObjectAdded: function(index, object) { tracksMenu.insertItem(index + 1, object) }
            onObjectRemoved: function(index, object) { tracksMenu.removeItem(object) }
        }
        MenuSeparator {}
        MenuItem { text: qsTr("Disable subtitles"); enabled: Player.hasMedia; onTriggered: Player.selectTrack("sub", -1) }
        MenuItem { text: qsTr("Load subtitle file…"); enabled: Player.hasMedia; onTriggered: subtitleDialog.open() }
    }
    DarkMenu {
        id: contextMenu
        MenuItem { text: qsTr("Open file…"); onTriggered: fileDialog.open() }
        MenuItem { text: qsTr("Open URL…"); onTriggered: openUrlDialog.open() }
        MenuItem { text: Player.paused ? qsTr("Play") : qsTr("Pause"); enabled: Player.hasMedia; onTriggered: Player.togglePause() }
        MenuItem { text: qsTr("Fullscreen"); onTriggered: window.toggleFullscreen() }
        MenuItem { text: qsTr("Playlist"); onTriggered: window.showRightPanel(0) }
        MenuSeparator {}
        MenuItem { text: qsTr("Settings…"); onTriggered: window.openSettings() }
    }

    // Unified modern OSD pill (volume, mute, seek, speed, feedback) cleanly below the title bar.
    ModernOSD {
        id: modernOsd
        anchors.horizontalCenter: parent.horizontalCenter
        y: (window.chromeShown ? Metrics.titleBarHeight : 0) + 18
        kind: window.osdKind
        text: window.osdText
        value: window.osdValue
        maxValue: window.osdMaxValue
        active: window.osdActive
        reduceEffects: window.reduceEffects
    }

    OpenUrlDialog {
        id: openUrlDialog
        onOpenedUrl: url => window.openMedia([url])
    }
    BusyIndicator { anchors.centerIn: video; running: Player.buffering; visible: running; width: 42; height: 42 }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Metrics.titleBarHeight + 22
        width: Math.min(window.width - 48, 480)
        height: errorLabel.implicitHeight + 28
        radius: 8
        color: "#E82C2427"
        visible: Player.error.length > 0
        Text {
            id: errorLabel
            anchors.fill: parent
            anchors.margins: 14
            text: Player.error
            color: "#FFD4D4"
            wrapMode: Text.Wrap
            font.pixelSize: 12
        }
    }

    Dialog {
        id: errorDialog
        anchors.centerIn: Overlay.overlay
        titleText: qsTr("Playback error")
        message: Player.error
        detailText: Player.error
        canRetry: window.lastPath !== ""
        onRetried: Player.openFile(window.lastPath)
        visible: Player.error.length > 0
        onVisibleChanged: visible ? open() : close()
    }

    // Native resize gestures preserve Windows snapping and multi-monitor behavior.
    Repeater {
        model: [
            { edges: Qt.LeftEdge, x: 0, y: 6, w: 5, h: window.height - 12, cursor: Qt.SizeHorCursor },
            { edges: Qt.RightEdge, x: window.width - 5, y: 6, w: 5, h: window.height - 12, cursor: Qt.SizeHorCursor },
            { edges: Qt.TopEdge, x: 6, y: 0, w: window.width - 12, h: 5, cursor: Qt.SizeVerCursor },
            { edges: Qt.BottomEdge, x: 6, y: window.height - 5, w: window.width - 12, h: 5, cursor: Qt.SizeVerCursor },
            { edges: Qt.LeftEdge | Qt.TopEdge, x: 0, y: 0, w: 6, h: 6, cursor: Qt.SizeFDiagCursor },
            { edges: Qt.RightEdge | Qt.TopEdge, x: window.width - 6, y: 0, w: 6, h: 6, cursor: Qt.SizeBDiagCursor },
            { edges: Qt.LeftEdge | Qt.BottomEdge, x: 0, y: window.height - 6, w: 6, h: 6, cursor: Qt.SizeBDiagCursor },
            { edges: Qt.RightEdge | Qt.BottomEdge, x: window.width - 6, y: window.height - 6, w: 6, h: 6, cursor: Qt.SizeFDiagCursor }
        ]
        MouseArea {
            required property var modelData
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            enabled: !window.fullscreen && window.visibility !== Window.Maximized
            cursorShape: modelData.cursor
            onPressed: window.startSystemResize(modelData.edges)
        }
    }

    SettingsWindow {
        id: settingsWindow
        visible: false
        mainWindow: window
        transientParent: window.musicMode ? musicModeWindow : window
    }
    HistoryWindow {
        id: historyWindow
        visible: false
        transientParent: window
    }
    InspectorWindow {
        id: inspectorWindow
        visible: false
        transientParent: window
    }
    MusicModeWindow {
        id: musicModeWindow
        objectName: "musicWindow"
        visible: false
        transientParent: null
        onExitRequested: window.setMusicMode(false)
        onSettingsRequested: window.openSettings()
        onOpenRequested: fileDialog.open()
        onFilesDropped: paths => window.openMedia(paths)
    }

    FileDialog {
        id: fileDialog
        parentWindow: window.musicMode ? musicModeWindow : window
        title: qsTr("Open media")
        fileMode: FileDialog.OpenFiles
        onAccepted: window.openMedia(selectedFiles)
    }
    FileDialog {
        id: subtitleDialog
        title: qsTr("Load subtitles")
        nameFilters: [qsTr("Subtitles (*.srt *.ass *.ssa *.vtt *.sub)"), qsTr("All files (*)")]
        onAccepted: Player.addSubtitle(selectedFile.toString())
    }
    Shortcut { sequence: "Space"; onActivated: { Player.togglePause(); window.revealControls() } }
    Shortcut { sequence: "Ctrl+O"; onActivated: fileDialog.open() }
    Shortcut { sequence: "Ctrl+U"; onActivated: openUrlDialog.open() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: window.close() }
    Shortcut { sequence: "F"; onActivated: window.toggleFullscreen() }
    Shortcut { sequence: "Alt+Return"; onActivated: window.toggleFullscreen() }
    Shortcut { sequence: "Escape"; onActivated: { if (window.pipMode) window.togglePip(); else if (window.fullscreen) window.showNormal(); else if (window.rightPanelOpen || window.leftPanelOpen) { window.rightPanelOpen = false; window.leftPanelOpen = false } } }
    Shortcut { sequence: "P"; onActivated: window.togglePip() }
    Shortcut { sequence: "T"; onActivated: if (typeof Prefs !== "undefined") Prefs.stayOnTop = !Prefs.stayOnTop; else window.stayOnTop = !window.stayOnTop }
    Shortcut { sequence: "M"; onActivated: Player.toggleMute() }
    Shortcut { sequence: "S"; onActivated: Player.screenshot() }
    Shortcut { sequence: "Left"; onActivated: Player.seekRelative(-(typeof Prefs !== "undefined" ? Prefs.arrowSeek : 5)) }
    Shortcut { sequence: "Right"; onActivated: Player.seekRelative(typeof Prefs !== "undefined" ? Prefs.arrowSeek : 5) }
    Shortcut { sequence: "Shift+Left"; onActivated: Player.seekRelative(-(typeof Prefs !== "undefined" ? Prefs.shiftSeek : 1)) }
    Shortcut { sequence: "Shift+Right"; onActivated: Player.seekRelative(typeof Prefs !== "undefined" ? Prefs.shiftSeek : 1) }
    Shortcut { sequence: "Up"; onActivated: Player.setVolume(Player.volume + (typeof Prefs !== "undefined" ? Prefs.volumeStep : 5)) }
    Shortcut { sequence: "Down"; onActivated: Player.setVolume(Player.volume - (typeof Prefs !== "undefined" ? Prefs.volumeStep : 5)) }
    Shortcut { sequence: "["; onActivated: Player.setSpeed(Player.speed - (typeof Prefs !== "undefined" ? Prefs.speedStep : 0.25)) }
    Shortcut { sequence: "]"; onActivated: Player.setSpeed(Player.speed + (typeof Prefs !== "undefined" ? Prefs.speedStep : 0.25)) }
    Shortcut { sequence: "Backspace"; onActivated: Player.setSpeed(1) }
    Shortcut { sequence: "."; onActivated: Player.frameStep() }
    Shortcut { sequence: ","; onActivated: Player.frameStep(true) }
    Shortcut { sequence: "Ctrl+L"; onActivated: window.showRightPanel(0) }
    Shortcut { sequence: "Ctrl+;"; onActivated: window.showRightPanel(1) }
    Shortcut { sequence: "Ctrl+Shift+L"; onActivated: window.showRightPanel(2) }
    Shortcut { sequence: "Ctrl+P"; onActivated: window.openSettings() }
    Shortcut { sequence: "Ctrl+I"; onActivated: inspectorWindow.show() }
    Shortcut { sequence: "Ctrl+Y"; onActivated: historyWindow.show() }
    Shortcut { sequence: "Ctrl+Shift+M"; enabled: Player.hasMedia; onActivated: window.setMusicMode(!window.musicMode) }
}
