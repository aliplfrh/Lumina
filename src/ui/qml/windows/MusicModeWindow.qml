import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../components"
import "../osc" as Osc

Controls.ApplicationWindow {
    id: window
    width: Metrics.musicWidth
    height: Metrics.musicHeight
    minimumWidth: 280
    minimumHeight: miniPlayer ? 120 : 300
    flags: window.stayOnTop ? Qt.Window | Qt.WindowStaysOnTopHint : Qt.Window
    visible: false
    color: Theme.bgWindowSecondary
    title: Player.title || qsTr("Music")
    font.family: Metrics.fontFamily
    palette.window: Theme.bgWindowSecondary
    palette.windowText: Theme.textPrimary
    palette.text: Theme.textPrimary
    palette.highlight: Theme.accent

    property bool artworkVisible: true
    property bool playlistVisible: false
    property bool stayOnTop: false
    readonly property bool miniPlayer: !artworkVisible && !playlistVisible

    signal exitRequested()
    signal openRequested()
    signal settingsRequested()
    signal filesDropped(var paths)

    function currentPlaylistIndex() {
        for (let i = 0; i < Player.playlist.length; ++i) {
            if (Player.playlist[i].current)
                return i
        }
        return -1
    }

    function mediaTitle(item) {
        if (!item) return ""
        return (item.current && Player.title) || item.title || item.label || item.filename || qsTr("Unknown track")
    }

    function mediaArtist(item) {
        if (!item) return ""
        return (item.current && Player.artist) || item.artist || ""
    }

    function formatDuration(seconds) {
        return seconds > 0 ? Player.formatTime(seconds) : "—:—"
    }

    onClosing: function(close) {
        close.accepted = false
        exitRequested()
    }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+P"; onActivated: window.settingsRequested() }
    Shortcut { sequence: "Shift+Left"; onActivated: Player.seekRelative(-Prefs.shiftSeek) }
    Shortcut { sequence: "Shift+Right"; onActivated: Player.seekRelative(Prefs.shiftSeek) }
    onArtworkVisibleChanged: {
        if (artworkVisible)
            height = Math.max(height, Metrics.musicHeight)
        else if (!playlistVisible)
            height = 120
    }
    onPlaylistVisibleChanged: {
        if (playlistVisible)
            height = Math.max(height, Metrics.musicHeight + 120)
        else if (!artworkVisible)
            height = 120
        else
            height = Math.min(height, Metrics.musicHeight)
    }

    Shortcut {
        sequence: "Ctrl+Shift+M"
        context: Qt.WindowShortcut
        onActivated: window.exitRequested()
    }
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: window.exitRequested()
    }
    Shortcut {
        sequence: "Space"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.togglePause()
    }
    Shortcut {
        sequence: "Left"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.seekRelative(-Prefs.arrowSeek)
    }
    Shortcut {
        sequence: "Right"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.seekRelative(Prefs.arrowSeek)
    }
    Shortcut {
        sequence: "Ctrl+Left"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.seekRelative(-30)
    }
    Shortcut {
        sequence: "Ctrl+Right"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.seekRelative(30)
    }
    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.setVolume(Player.volume + Prefs.volumeStep)
    }
    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        enabled: !playlist.activeFocus
        onActivated: Player.setVolume(Player.volume - Prefs.volumeStep)
    }
    Shortcut {
        sequence: "M"
        context: Qt.WindowShortcut
        onActivated: Player.toggleMute()
    }
    Shortcut {
        sequence: "PageUp"
        context: Qt.WindowShortcut
        onActivated: Player.nextFile(true)
    }
    Shortcut {
        sequence: "PageDown"
        context: Qt.WindowShortcut
        onActivated: Player.nextFile()
    }
    Shortcut {
        sequence: "Ctrl+O"
        context: Qt.WindowShortcut
        onActivated: window.openRequested()
    }
    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.WindowShortcut
        onActivated: window.playlistVisible = !window.playlistVisible
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: musicMenu.popup()
    }
    DarkMenu {
        id: musicMenu
        Controls.MenuItem { text: qsTr("Open files…"); onTriggered: window.openRequested() }
        Controls.MenuItem {
            text: window.miniPlayer ? qsTr("Expand music player") : qsTr("Mini player")
            onTriggered: {
                const expand = window.miniPlayer
                window.playlistVisible = false
                window.artworkVisible = expand
            }
        }
        Controls.MenuItem { text: qsTr("Exit Music Mode"); onTriggered: window.exitRequested() }
        Controls.MenuItem { text: qsTr("Settings…"); onTriggered: window.settingsRequested() }
    }

    DropArea {
        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: function(drop) {
            if (!drop.hasUrls)
                return
            const paths = []
            for (let i = 0; i < drop.urls.length; ++i) {
                const path = drop.urls[i].toString()
                if (path.startsWith("file:"))
                    paths.push(path)
            }
            if (paths.length)
                window.filesDropped(paths)
            drop.acceptProposedAction()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: window.miniPlayer ? Metrics.space1 : Metrics.space4
        spacing: window.miniPlayer ? 0 : Metrics.space2

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Metrics.hitSmall
            spacing: Metrics.space1
            Text {
                Layout.fillWidth: true
                text: qsTr("NOW PLAYING")
                color: Theme.textTertiary
                font.pixelSize: Metrics.fontCaption
                font.weight: Font.DemiBold
                font.letterSpacing: Metrics.sectionLetterSpacing
                elide: Text.ElideRight
                visible: !window.miniPlayer
            }
            Text {
                visible: window.miniPlayer
                Layout.fillWidth: true
                Layout.leftMargin: Metrics.space2
                text: Player.title || qsTr("Nothing playing")
                color: Theme.textPrimary
                font.pixelSize: Metrics.fontBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            ToggleButton {
                visible: !window.miniPlayer
                glyph: "pin"
                label: qsTr("Always on top")
                toggled: window.stayOnTop
                onClicked: window.stayOnTop = checked
            }
            ToggleButton {
                visible: !window.miniPlayer
                glyph: "album-placeholder"
                label: window.artworkVisible ? qsTr("Hide artwork") : qsTr("Show artwork")
                toggled: window.artworkVisible
                onClicked: window.artworkVisible = checked
            }
            IconButton {
                visible: !window.miniPlayer
                glyph: "open"
                label: qsTr("Open files")
                onClicked: window.openRequested()
            }
            IconButton {
                glyph: window.miniPlayer ? "chevron-down" : "close"
                label: window.miniPlayer ? qsTr("Expand music player") : qsTr("Exit music mode")
                onClicked: {
                    if (window.miniPlayer)
                        window.artworkVisible = true
                    else
                        window.exitRequested()
                }
            }
        }

        Rectangle {
            id: artworkFrame
            visible: window.artworkVisible
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: height
            Layout.maximumHeight: 220
            Layout.preferredHeight: Math.min(220, Math.max(120, window.width - Metrics.space8))
            Layout.minimumHeight: 120
            radius: Metrics.radiusArtwork
            color: Theme.bgCard
            border.width: Metrics.hairline
            border.color: Theme.stroke
            clip: true

            Image {
                id: cover
                anchors.fill: parent
                anchors.margins: Metrics.space2
                source: Player.artworkUrl || "qrc:/icons/doc/default-album-art.png"
                sourceSize: Qt.size(440, 440)
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
                visible: status === Image.Ready
            }
            Column {
                anchors.centerIn: parent
                spacing: Metrics.space2
                visible: cover.status !== Image.Ready
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Metrics.iconSize24 * 2
                    height: width
                    source: "qrc:/icons/album-placeholder.svg"
                    opacity: 0.55
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No artwork")
                    color: Theme.textTertiary
                    font.pixelSize: Metrics.fontSmall
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !window.miniPlayer
            spacing: Metrics.space1
            Text {
                Layout.fillWidth: true
                text: Player.title || qsTr("Nothing playing")
                color: Theme.textPrimary
                font.pixelSize: window.miniPlayer ? Metrics.fontBody : Metrics.fontTitle
                font.weight: Font.DemiBold
                horizontalAlignment: window.miniPlayer ? Text.AlignLeft : Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            Text {
                Layout.fillWidth: true
                text: {
                    const artist = Player.artist || qsTr("Unknown artist")
                    return Player.album ? artist + "  ·  " + Player.album : artist
                }
                color: Theme.textSecondary
                font.pixelSize: Metrics.fontSmall
                horizontalAlignment: window.miniPlayer ? Text.AlignLeft : Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                visible: !window.miniPlayer
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            SeekSlider {
                id: seek
                Layout.fillWidth: true
                Layout.preferredHeight: window.miniPlayer ? Metrics.hitSmall : implicitHeight
                label: qsTr("Music position")
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !window.miniPlayer
                Text {
                    text: Player.formatTime(Player.position)
                    color: Theme.textTertiary
                    font.pixelSize: Metrics.fontCaption
                    font.features: { "tnum": 1 }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: Player.formatTime(Math.max(0, Player.duration - Player.position))
                    color: Theme.textTertiary
                    font.pixelSize: Metrics.fontCaption
                    font.features: { "tnum": 1 }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: window.miniPlayer ? Metrics.space1 : Metrics.space2
            Item { Layout.fillWidth: true }
            IconButton {
                glyph: "previous"
                label: qsTr("Previous track")
                onClicked: Player.nextFile(true)
            }
            IconButton {
                glyph: Player.paused ? "play" : "pause"
                width: window.miniPlayer ? Metrics.hitSmall : Metrics.hitLarge
                height: window.miniPlayer ? Metrics.hitSmall : Metrics.hitLarge
                glyphSize: window.miniPlayer ? Metrics.iconSize : Metrics.iconSize24
                label: Player.paused ? qsTr("Play") : qsTr("Pause")
                enabled: Player.hasMedia
                onClicked: Player.togglePause()
            }
            IconButton {
                width: window.miniPlayer ? Metrics.hitSmall : implicitWidth
                height: window.miniPlayer ? Metrics.hitSmall : implicitHeight
                glyph: "next"
                label: qsTr("Next track")
                onClicked: Player.nextFile()
            }
            IconButton {
                width: window.miniPlayer ? Metrics.hitSmall : implicitWidth
                height: window.miniPlayer ? Metrics.hitSmall : implicitHeight
                glyph: Player.muted ? "muted" : "volume"
                label: Player.muted ? qsTr("Unmute") : qsTr("Mute")
                onClicked: Player.toggleMute()
            }
            Osc.VolumeSlider {
                Layout.preferredWidth: Metrics.volumeWidth
                Layout.minimumWidth: 44
            }
            IconButton {
                width: window.miniPlayer ? Metrics.hitSmall : implicitWidth
                height: window.miniPlayer ? Metrics.hitSmall : implicitHeight
                glyph: "playlist"
                label: window.playlistVisible ? qsTr("Hide playlist") : qsTr("Show playlist")
                checked: window.playlistVisible
                onClicked: window.playlistVisible = !window.playlistVisible
            }
            Item { Layout.fillWidth: true }
        }

        ListView {
            id: playlist
            visible: window.playlistVisible
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: visible ? 72 : 0
            clip: true
            spacing: Metrics.space1 / 2
            model: Player.playlist
            currentIndex: window.currentPlaylistIndex()
            Accessible.name: qsTr("Playlist")
            Accessible.role: Accessible.List
            delegate: Controls.ItemDelegate {
                id: trackRow
                required property int index
                required property var modelData
                width: playlist.width
                height: Metrics.sidebarRowHeight
                highlighted: index === playlist.currentIndex
                Accessible.name: window.mediaTitle(modelData)
                Accessible.description: [window.mediaArtist(modelData),
                                         window.formatDuration(modelData.duration)]
                                        .filter(function(part) { return part.length > 0 }).join(", ")
                Accessible.selected: highlighted
                onClicked: Player.playIndex(index)

                contentItem: RowLayout {
                    spacing: Metrics.space2
                    Text {
                        Layout.preferredWidth: 22
                        text: modelData.track || modelData.trackNumber || (index + 1)
                        color: trackRow.highlighted ? Theme.accent : Theme.textTertiary
                        font.pixelSize: Metrics.fontCaption
                        horizontalAlignment: Text.AlignHCenter
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: window.mediaTitle(modelData)
                            color: trackRow.highlighted ? Theme.textPrimary : Theme.textSecondary
                            font.pixelSize: Metrics.fontSmall
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: window.mediaArtist(modelData)
                            color: Theme.textTertiary
                            font.pixelSize: Metrics.fontCaption
                            elide: Text.ElideRight
                            visible: text.length > 0
                        }
                    }
                    Text {
                        text: window.formatDuration(modelData.current ? Player.duration : modelData.duration)
                        color: Theme.textTertiary
                        font.pixelSize: Metrics.fontCaption
                        font.features: { "tnum": 1 }
                    }
                }
                background: Rectangle {
                    radius: Metrics.radiusControl
                    color: trackRow.highlighted ? Qt.rgba(
                               Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                         : trackRow.hovered ? Theme.bgControlHover : "transparent"
                }
            }
            Text {
                anchors.centerIn: parent
                visible: playlist.count === 0
                text: qsTr("Your playlist is empty")
                color: Theme.textTertiary
                font.pixelSize: Metrics.fontSmall
            }
        }
    }
}
