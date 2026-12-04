import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Lumina 1.0
import "osc"

ApplicationWindow {
    id: window
    width: 960
    height: 600
    minimumWidth: pipMode ? 280 : 500
    minimumHeight: pipMode ? 158 : 300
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
    property bool blurEnabled: true
    property bool keepControls: false
    property bool stayOnTop: false
    property bool controlsAwake: false
    property bool pipMode: false
    property rect savedGeometry: Qt.rect(0, 0, 960, 600)
    property string toastText: ""
    readonly property bool fullscreen: visibility === Window.FullScreen
    readonly property bool menuOpen: tracksMenu.opened || settingsMenu.opened
                                    || playlistDrawer.opened || fileDialog.visible
                                    || subtitleDialog.visible || contextMenu.opened
    readonly property bool controlsShown: SmokeTest || keepControls || controlsAwake
                                          || Player.paused || !Player.hasMedia
                                          || menuOpen || osc.hovered || osc.interacting
    readonly property bool chromeShown: !pipMode && (!fullscreen || controlsShown)

    function revealControls() {
        controlsAwake = true
        autoHide.restart()
    }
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
            width = 360
            height = 203
        } else {
            pipMode = false
            width = savedGeometry.width
            height = savedGeometry.height
            x = savedGeometry.x
            y = savedGeometry.y
        }
        Chrome.setAlwaysOnTop(pipMode || stayOnTop)
        revealControls()
    }
    function openMedia(urls) {
        if (urls.length === 1 && /\.(srt|ass|ssa|vtt|sub)$/i.test(urls[0].toString()) && Player.hasMedia)
            Player.addSubtitle(urls[0].toString())
        else
            Player.openFiles(urls.map(function(url) { return url.toString() }))
        revealControls()
    }
    onStayOnTopChanged: Chrome.setAlwaysOnTop(pipMode || stayOnTop)

    Timer { id: autoHide; interval: Theme.autoHideMs; onTriggered: window.controlsAwake = false }
    Timer { id: toastTimer; interval: 1200; onTriggered: window.toastText = "" }
    Timer { id: clickTimer; interval: 220; onTriggered: Player.togglePause() }
    Connections {
        target: Player
        function onToastRequested(text) { window.toastText = text; toastTimer.restart() }
        function onHasMediaChanged() { if (Player.hasMedia) window.controlsAwake = false }
    }

    MpvRenderItem {
        id: video
        objectName: "videoSurface"
        x: 0
        y: window.fullscreen || window.pipMode ? 0 : Theme.titleBarHeight
        width: parent.width
        height: parent.height - y
    }
    MouseArea {
        anchors.fill: video
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) contextMenu.popup()
            else if (window.pipMode) window.startSystemMove()
            else if (Player.hasMedia) clickTimer.restart()
            else fileDialog.open()
        }
        onDoubleClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                clickTimer.stop()
                window.toggleFullscreen()
            }
        }
        onWheel: function(wheel) {
            Player.setVolume(Player.volume + (wheel.angleDelta.y > 0 ? 5 : -5))
            window.revealControls()
        }
    }
    HoverHandler {
        onPointChanged: window.revealControls()
        cursorShape: window.fullscreen && !window.controlsShown ? Qt.BlankCursor : Qt.ArrowCursor
    }
    DropArea {
        anchors.fill: parent
        onDropped: function(drop) {
            if (drop.hasUrls && window.renderReady) {
                window.openMedia(drop.urls)
                drop.acceptProposedAction()
            }
        }
    }

    Column {
        anchors.centerIn: video
        spacing: 12
        visible: !Player.hasMedia
        Rectangle {
            width: 58
            height: 58
            radius: 29
            color: "#161618"
            border.color: "#353538"
            anchors.horizontalCenter: parent.horizontalCenter
            Image {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 2
                width: 24
                height: 24
                opacity: 0.72
                source: "qrc:/icons/play.svg"
                sourceSize: Qt.size(48, 48)
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Lumina")
            color: Theme.titleText
            font.pixelSize: 28
            font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Drop a video here")
            color: Theme.mutedText
            font.pixelSize: 13
        }
        Button {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Open file…")
            font.pixelSize: 12
            enabled: window.renderReady
            onClicked: fileDialog.open()
            Accessible.name: qsTr("Open a video")
            background: Rectangle {
                implicitWidth: 112
                implicitHeight: 32
                radius: 6
                color: parent.hovered ? "#353538" : "#262628"
                border.color: "#48484B"
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Ctrl + O")
            color: "#6C6C73"
            font.pixelSize: 11
        }
    }

    Rectangle {
        id: titleBar
        objectName: "titleBar"
        width: parent.width
        height: Theme.titleBarHeight
        color: Theme.titleBarBg
        opacity: window.chromeShown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.fadeMs } }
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
            x: 9
            height: parent.height
            spacing: 2
            Repeater {
                model: [
                    { name: qsTr("Close"), color: "#FF5F57", icon: "close" },
                    { name: qsTr("Minimize"), color: "#FEBC2E", icon: "minus" },
                    { name: qsTr("Fullscreen"), color: "#28C840", icon: "maximize" }
                ]
                delegate: ToolButton {
                    required property var modelData
                    required property int index
                    width: 20
                    height: titleBar.height
                    padding: 0
                    display: AbstractButton.IconOnly
                    icon.source: "qrc:/icons/" + modelData.icon + ".svg"
                    icon.width: 9
                    icon.height: 9
                    icon.color: hovered || visualFocus ? "#80141414" : "transparent"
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
                            color: parent.parent.modelData.color
                            border.width: 0.5
                            border.color: "#40000000"
                            opacity: window.active ? 1 : 0.65
                        }
                    }
                }
            }
        }
        Image {
            id: fileIcon
            x: 85
            anchors.verticalCenter: parent.verticalCenter
            width: 11
            height: 14
            source: "qrc:/icons/file.svg"
            visible: Player.hasMedia
        }
        Text {
            anchors.left: fileIcon.visible ? fileIcon.right : trafficLights.right
            anchors.leftMargin: 6
            anchors.right: titleOpen.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: Player.title || qsTr("Lumina")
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
            text: qsTr("Open…")
            font.pixelSize: 11
            opacity: hovered || visualFocus ? 1 : 0.65
            onClicked: fileDialog.open()
            Accessible.name: qsTr("Open a video")
            background: Item {}
        }
    }

    FloatingOSC {
        id: osc
        videoSource: video
        width: Math.min(Theme.oscMaxWidth, Math.max(Theme.oscMinWidth, window.width * Theme.oscWidthRatio))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.min(Theme.oscBottomMargin, window.height * 0.16)
        blurEnabled: window.blurEnabled
        fullscreen: window.fullscreen
        opacity: window.controlsShown && Player.hasMedia && !window.pipMode ? 1 : 0
        visible: opacity > 0
        enabled: opacity > 0.1
        Behavior on opacity { NumberAnimation { duration: Theme.fadeMs; easing.type: Easing.OutCubic } }
        onFullscreenRequested: window.toggleFullscreen()
        onPipRequested: window.togglePip()
        onTracksRequested: tracksMenu.open()
        onPlaylistRequested: playlistDrawer.opened ? playlistDrawer.close() : playlistDrawer.open()
        onSettingsRequested: settingsMenu.open()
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
        x: Math.min(window.width - width - 12, osc.x + osc.width - width)
        y: Math.max(Theme.titleBarHeight + 8, osc.y - height - 8)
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
        MenuSeparator {}
        MenuItem { text: qsTr("Picture in picture"); onTriggered: window.togglePip() }
        MenuItem { text: qsTr("Fullscreen"); onTriggered: window.toggleFullscreen() }
    }
    DarkMenu {
        id: tracksMenu
        x: Math.min(window.width - width - 12, osc.x + osc.width - width)
        y: Math.max(Theme.titleBarHeight + 8, osc.y - height - 8)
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
        MenuItem { text: Player.paused ? qsTr("Play") : qsTr("Pause"); enabled: Player.hasMedia; onTriggered: Player.togglePause() }
        MenuItem { text: qsTr("Fullscreen"); onTriggered: window.toggleFullscreen() }
        MenuItem { text: qsTr("Playlist"); onTriggered: playlistDrawer.open() }
    }

    Drawer {
        id: playlistDrawer
        width: Math.min(310, window.width * 0.6)
        height: window.height - (window.fullscreen ? 0 : Theme.titleBarHeight)
        y: window.fullscreen ? 0 : Theme.titleBarHeight
        edge: Qt.RightEdge
        modal: false
        dim: false
        interactive: false
        background: Rectangle { color: "#F0262629"; border.color: "#38383C" }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                Text { text: qsTr("Playlist"); color: Theme.text; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true }
                IconButton { glyph: "close"; label: qsTr("Close playlist"); onClicked: playlistDrawer.close() }
            }
            ListView {
                id: playlistView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: Player.playlist
                spacing: 3
                delegate: ItemDelegate {
                    required property var modelData
                    required property int index
                    width: playlistView.width
                    height: 42
                    padding: 10
                    text: modelData.label
                    Accessible.name: text
                    onClicked: Player.playIndex(index)
                    background: Rectangle { radius: 6; color: modelData.current ? "#45454A" : parent.hovered ? "#36363A" : "transparent" }
                    contentItem: Text {
                        text: parent.text
                        color: Theme.text
                        font.pixelSize: 12
                        elide: Text.ElideMiddle
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
            Button { text: qsTr("Open files…"); Layout.fillWidth: true; onClicked: fileDialog.open() }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 24
        anchors.topMargin: window.chromeShown ? Theme.titleBarHeight + 20 : 24
        width: toastLabel.implicitWidth + 28
        height: 40
        radius: 8
        color: "#D92A2A2D"
        opacity: window.toastText ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Text { id: toastLabel; anchors.centerIn: parent; text: window.toastText; color: Theme.text; font.pixelSize: 14 }
    }
    BusyIndicator { anchors.centerIn: video; running: Player.buffering; visible: running; width: 42; height: 42 }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Theme.titleBarHeight + 22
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

    FileDialog {
        id: fileDialog
        title: qsTr("Open a video")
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
    Shortcut { sequence: "Ctrl+Q"; onActivated: window.close() }
    Shortcut { sequence: "F"; onActivated: window.toggleFullscreen() }
    Shortcut { sequence: "Alt+Return"; onActivated: window.toggleFullscreen() }
    Shortcut { sequence: "Escape"; onActivated: { if (window.pipMode) window.togglePip(); else if (window.fullscreen) window.showNormal(); else playlistDrawer.close() } }
    Shortcut { sequence: "P"; onActivated: window.togglePip() }
    Shortcut { sequence: "T"; onActivated: window.stayOnTop = !window.stayOnTop }
    Shortcut { sequence: "M"; onActivated: Player.toggleMute() }
    Shortcut { sequence: "Left"; onActivated: Player.seekRelative(-5) }
    Shortcut { sequence: "Right"; onActivated: Player.seekRelative(5) }
    Shortcut { sequence: "Up"; onActivated: Player.setVolume(Player.volume + 5) }
    Shortcut { sequence: "Down"; onActivated: Player.setVolume(Player.volume - 5) }
    Shortcut { sequence: "["; onActivated: Player.setSpeed(Player.speed - 0.25) }
    Shortcut { sequence: "]"; onActivated: Player.setSpeed(Player.speed + 0.25) }
    Shortcut { sequence: "Backspace"; onActivated: Player.setSpeed(1) }
    Shortcut { sequence: "."; onActivated: Player.frameStep() }
    Shortcut { sequence: ","; onActivated: Player.frameStep(true) }
    Shortcut { sequence: "Ctrl+L"; onActivated: playlistDrawer.opened ? playlistDrawer.close() : playlistDrawer.open() }
    Shortcut { sequence: "Ctrl+P"; onActivated: settingsMenu.open() }
}
