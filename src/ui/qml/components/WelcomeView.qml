import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

/* Unified empty/launch view matching Lumina's Settings and Sidebar design language. */
Item {
    id: root
    property bool renderReady: true
    property bool draggingFile: false
    property var recentFiles: []
    property string appVersion: ""
    property bool showDefaultBanner: false
    property int pendingDefaultCount: 0
    property bool defaultRegistered: false

    signal openFileRequested()
    signal openUrlRequested()
    signal openSettingsRequested()
    signal openRecentRequested(string path)
    signal removeRecentRequested(string path)
    signal clearRecentRequested()
    signal setDefaultRequested()
    signal dismissDefaultBannerRequested()

    readonly property bool compact: width < 680

    // Clean layered dark surface matching SettingsWindow (#1E1E1E) with subtle depth.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: "#202126" }
            GradientStop { position: 1.0; color: "#17171A" }
        }
    }

    // Center content frame.
    Item {
        id: contentFrame
        anchors.centerIn: parent
        anchors.verticalCenterOffset: defaultBanner.visible ? -26 : 0
        width: Math.min(parent.width - 48, root.compact ? 380 : 780)
        height: Math.min(parent.height - (defaultBanner.visible ? 104 : 48), root.compact ? 420 : 410)

        RowLayout {
            anchors.fill: parent
            spacing: Metrics.space6

            // Left column: Brand identity + primary actions.
            ColumnLayout {
                Layout.preferredWidth: root.compact ? parent.width : 256
                Layout.fillWidth: root.compact
                Layout.fillHeight: true
                spacing: Metrics.space4

                Item { Layout.fillHeight: true; visible: !root.compact }

                // App icon + brand header
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Metrics.space2

                    RowLayout {
                        Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignLeft
                        spacing: Metrics.space3

                        Rectangle {
                            width: 56
                            height: 56
                            radius: 14
                            color: Theme.bgCard
                            border.width: Metrics.hairline
                            border.color: Qt.rgba(1, 1, 1, 0.12)

                            Image {
                                anchors.centerIn: parent
                                width: 40
                                height: 40
                                source: "qrc:/branding/lumina.png"
                                sourceSize: Qt.size(80, 80)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }

                        ColumnLayout {
                            spacing: 3
                            RowLayout {
                                spacing: Metrics.space2
                                Text {
                                    text: qsTr("Lumina")
                                    color: Theme.textPrimary
                                    font.pixelSize: 22
                                    font.weight: Font.DemiBold
                                }
                                Rectangle {
                                    visible: root.appVersion !== ""
                                    implicitWidth: verText.implicitWidth + 12
                                    implicitHeight: 18
                                    radius: Metrics.radiusChip
                                    color: Theme.bgControl
                                    border.width: Metrics.hairline
                                    border.color: Theme.stroke
                                    Text {
                                        id: verText
                                        anchors.centerIn: parent
                                        text: "v" + root.appVersion
                                        color: Theme.textTertiary
                                        font.pixelSize: Metrics.fontCaption
                                    }
                                }
                            }
                            Text {
                                text: qsTr("A quiet, fast media player")
                                color: Theme.textTertiary
                                font.pixelSize: Metrics.fontSmall
                            }
                        }
                    }
                }

                // Primary Open button
                Controls.Button {
                    id: primaryOpenBtn
                    Layout.fillWidth: true
                    implicitHeight: 38
                    enabled: root.renderReady
                    focusPolicy: Qt.StrongFocus
                    Accessible.name: qsTr("Open File")
                    onClicked: root.openFileRequested()

                    contentItem: RowLayout {
                        spacing: Metrics.space2
                        Image {
                            source: "qrc:/icons/folder.svg"
                            sourceSize: Qt.size(16, 16)
                            width: 15
                            height: 15
                            opacity: 0.95
                        }
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Open File…")
                            color: "#FFFFFF"
                            font.pixelSize: Metrics.fontBody
                            font.weight: Font.DemiBold
                            opacity: primaryOpenBtn.enabled ? 1 : 0.45
                        }
                        Text {
                            text: "Ctrl+O"
                            color: Qt.rgba(1, 1, 1, 0.72)
                            font.pixelSize: Metrics.fontCaption
                            font.family: Metrics.fontMono
                        }
                    }

                    background: Rectangle {
                        radius: Metrics.radiusControl + 2
                        color: Theme.accent
                        border.width: primaryOpenBtn.visualFocus ? Metrics.focusRing : 0
                        border.color: "#FFFFFF"
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "#FFFFFF"
                            opacity: !primaryOpenBtn.enabled ? 0 : primaryOpenBtn.down ? 0.14 : primaryOpenBtn.hovered ? 0.08 : 0
                        }
                    }
                }

                // Secondary actions card (matches Settings PrefSection card styling)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: actionCol.implicitHeight + 8
                    radius: Metrics.settingsCardRadius
                    color: Theme.bgCard
                    border.width: Metrics.hairline
                    border.color: Theme.stroke

                    ColumnLayout {
                        id: actionCol
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 2

                        Repeater {
                            model: [
                                { id: "url", label: qsTr("Open URL…"), glyph: "link", shortcut: "Ctrl+U" },
                                { id: "settings", label: qsTr("Settings…"), glyph: "settings", shortcut: "Ctrl+P" }
                            ]
                            delegate: Controls.ItemDelegate {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: 36
                                enabled: root.renderReady || modelData.id === "settings"
                                Accessible.name: modelData.label
                                onClicked: {
                                    if (modelData.id === "url") root.openUrlRequested()
                                    else if (modelData.id === "settings") root.openSettingsRequested()
                                }
                                background: Rectangle {
                                    radius: Metrics.radiusControl
                                    color: parent.down ? Theme.bgControlPressed
                                         : parent.hovered ? Theme.bgControlHover : "transparent"
                                }
                                contentItem: RowLayout {
                                    spacing: Metrics.space2 + 2
                                    Image {
                                        source: "qrc:/icons/" + modelData.glyph + ".svg"
                                        sourceSize: Qt.size(16, 16)
                                        width: 15
                                        height: 15
                                        opacity: 0.8
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        color: Theme.textPrimary
                                        font.pixelSize: Metrics.fontBody
                                    }
                                    Text {
                                        text: modelData.shortcut
                                        color: Theme.textTertiary
                                        font.pixelSize: Metrics.fontCaption
                                        font.family: Metrics.fontMono
                                    }
                                }
                            }
                        }
                    }
                }

                // Compact drop hint when right panel is hidden
                Text {
                    visible: root.compact
                    Layout.alignment: Qt.AlignHCenter
                    text: root.draggingFile ? qsTr("Release to play") : qsTr("Or drop any video or audio file here")
                    color: root.draggingFile ? Theme.accent : Theme.textTertiary
                    font.pixelSize: Metrics.fontSmall
                }

                Item { Layout.fillHeight: true }
            }

            // Right column: Recent files + interactive drop surface
            Rectangle {
                visible: !root.compact
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Metrics.radiusPanel
                color: root.draggingFile ? Qt.rgba(10 / 255, 132 / 255, 255 / 255, 0.08) : Theme.bgCard
                border.width: root.draggingFile ? 1.5 : Metrics.hairline
                border.color: root.draggingFile ? Theme.accent : Theme.stroke
                clip: true

                Behavior on border.color { ColorAnimation { duration: 140 } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Metrics.space4
                    spacing: Metrics.space3

                    // Header row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Metrics.space2
                        Image {
                            source: "qrc:/icons/history.svg"
                            sourceSize: Qt.size(16, 16)
                            width: 14
                            height: 14
                            opacity: 0.65
                        }
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Recent")
                            color: Theme.textSecondary
                            font.pixelSize: Metrics.fontBody
                            font.weight: Font.DemiBold
                        }
                        Controls.ToolButton {
                            visible: root.recentFiles.length > 0
                            text: qsTr("Clear")
                            font.pixelSize: Metrics.fontSmall
                            leftPadding: 8
                            rightPadding: 8
                            implicitHeight: 24
                            onClicked: root.clearRecentRequested()
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: parent.hovered ? Theme.textPrimary : Theme.textTertiary
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: Metrics.radiusControl
                                color: parent.hovered ? Theme.bgControlHover : "transparent"
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: Metrics.hairline
                        color: Theme.separator
                    }

                    // Recent files list
                    ListView {
                        id: recentList
                        visible: root.recentFiles.length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 2
                        model: root.recentFiles

                        Controls.ScrollBar.vertical: Controls.ScrollBar {
                            policy: Controls.ScrollBar.AsNeeded
                        }

                        delegate: Controls.ItemDelegate {
                            id: recentDelegate
                            required property var modelData
                            required property int index
                            width: recentList.width
                            height: 46
                            enabled: root.renderReady
                            Accessible.name: modelData.title
                            Accessible.role: Accessible.ListItem
                            onClicked: root.openRecentRequested(modelData.path)

                            background: Rectangle {
                                radius: Metrics.radiusControl
                                color: recentDelegate.down ? Theme.bgControlPressed
                                     : recentDelegate.hovered ? Theme.bgControlHover : "transparent"
                            }

                            contentItem: RowLayout {
                                spacing: Metrics.space3

                                Item {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    FileIcon {
                                        anchors.centerIn: parent
                                        visible: !recentDelegate.modelData.isUrl
                                        iconSize: 32
                                        width: 28
                                        height: 28
                                        fileName: recentDelegate.modelData.title
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        visible: !!recentDelegate.modelData.isUrl
                                        width: 28
                                        height: 28
                                        radius: 6
                                        color: Theme.bgControl
                                        Image {
                                            anchors.centerIn: parent
                                            source: "qrc:/icons/globe.svg"
                                            sourceSize: Qt.size(16, 16)
                                            width: 15
                                            height: 15
                                            opacity: 0.8
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: recentDelegate.modelData.title
                                        color: Theme.textPrimary
                                        font.pixelSize: Metrics.fontBody
                                        font.weight: Font.Medium
                                        elide: Text.ElideMiddle
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: recentDelegate.modelData.folder
                                        color: Theme.textTertiary
                                        font.pixelSize: Metrics.fontCaption
                                        elide: Text.ElideLeft
                                    }
                                }

                                Controls.ToolButton {
                                    id: removeBtn
                                    visible: recentDelegate.hovered || hovered
                                    implicitWidth: 24
                                    implicitHeight: 24
                                    padding: 0
                                    display: Controls.AbstractButton.IconOnly
                                    icon.source: "qrc:/icons/close.svg"
                                    icon.width: 10
                                    icon.height: 10
                                    icon.color: hovered ? Theme.textPrimary : Theme.textTertiary
                                    Accessible.name: qsTr("Remove from recent")
                                    onClicked: root.removeRecentRequested(recentDelegate.modelData.path)
                                    background: Rectangle {
                                        radius: 5
                                        color: removeBtn.hovered ? Theme.bgControlHover : "transparent"
                                    }
                                }
                            }
                        }
                    }

                    // Interactive empty drop state when no recent files exist
                    Item {
                        visible: root.recentFiles.length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: root.renderReady
                            onClicked: root.openFileRequested()
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 24, 320)
                            spacing: Metrics.space3

                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: 52
                                height: 52
                                radius: 14
                                color: root.draggingFile ? Qt.rgba(10 / 255, 132 / 255, 255 / 255, 0.18) : Theme.bgControl
                                border.width: Metrics.hairline
                                border.color: root.draggingFile ? Theme.accent : Theme.stroke

                                Image {
                                    anchors.centerIn: parent
                                    source: "qrc:/icons/video.svg"
                                    sourceSize: Qt.size(24, 24)
                                    width: 24
                                    height: 24
                                    opacity: root.draggingFile ? 1.0 : 0.72
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.draggingFile ? qsTr("Release to play") : qsTr("Drop a video or audio file here")
                                color: root.draggingFile ? Theme.accent : Theme.textPrimary
                                font.pixelSize: Metrics.fontTitle
                                font.weight: Font.Medium
                            }

                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Click anywhere here or press Ctrl+O to browse.\nSupports MKV, MP4, WebM, FLAC, MP3, and subtitles.")
                                color: Theme.textTertiary
                                font.pixelSize: Metrics.fontSmall
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                lineHeight: 1.35
                            }
                        }
                    }

                    // Bottom keyboard hint strip
                    Rectangle {
                        Layout.fillWidth: true
                        height: Metrics.hairline
                        color: Theme.separator
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Metrics.space4

                        Text {
                            Layout.fillWidth: true
                            text: root.draggingFile ? qsTr("Drop files to start playback") : qsTr("Drag & drop supported anywhere in this window")
                            color: root.draggingFile ? Theme.accent : Theme.textTertiary
                            font.pixelSize: Metrics.fontCaption
                            elide: Text.ElideRight
                        }

                        Row {
                            spacing: Metrics.space2
                            Repeater {
                                model: [
                                    { key: "Space", desc: qsTr("Play") },
                                    { key: "F", desc: qsTr("Fullscreen") }
                                ]
                                delegate: Row {
                                    required property var modelData
                                    spacing: 4
                                    Rectangle {
                                        implicitWidth: keyLbl.implicitWidth + 10
                                        implicitHeight: 18
                                        radius: 4
                                        color: Theme.bgControl
                                        border.width: Metrics.hairline
                                        border.color: Theme.stroke
                                        Text {
                                            id: keyLbl
                                            anchors.centerIn: parent
                                            text: modelData.key
                                            color: Theme.textSecondary
                                            font.pixelSize: 10
                                            font.family: Metrics.fontMono
                                        }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.desc
                                        color: Theme.textTertiary
                                        font.pixelSize: Metrics.fontCaption
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Subtle dismissible 1-click default-app banner at the bottom of the welcome screen.
    Rectangle {
        id: defaultBanner
        visible: root.showDefaultBanner
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Metrics.space4
        width: Math.min(parent.width - 48, root.compact ? 380 : 780)
        height: 46
        radius: Metrics.settingsCardRadius
        color: Qt.rgba(10 / 255, 132 / 255, 255 / 255, 0.11)
        border.width: Metrics.hairline
        border.color: Qt.rgba(10 / 255, 132 / 255, 255 / 255, 0.30)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Metrics.space3 + 2
            anchors.rightMargin: Metrics.space2
            spacing: Metrics.space3

            Rectangle {
                width: 8
                height: 8
                radius: 4
                color: Theme.accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: root.defaultRegistered && root.pendingDefaultCount > 0
                          ? qsTr("Make Lumina your default player (%1 format(s) still open in another app)").arg(root.pendingDefaultCount)
                          : qsTr("Make Lumina your default media player")
                    color: Theme.textPrimary
                    font.pixelSize: Metrics.fontSmall
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Text {
                    visible: !root.compact
                    Layout.fillWidth: true
                    text: qsTr("Opens Windows Default apps directly on Lumina so you can confirm in one click.")
                    color: Theme.textSecondary
                    font.pixelSize: Metrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            PushButton {
                tone: "accent"
                text: qsTr("Set as default")
                onClicked: root.setDefaultRequested()
            }

            Controls.ToolButton {
                id: dismissBannerBtn
                implicitWidth: 26
                implicitHeight: 26
                padding: 0
                display: Controls.AbstractButton.IconOnly
                icon.source: "qrc:/icons/close.svg"
                icon.width: 10
                icon.height: 10
                icon.color: hovered ? Theme.textPrimary : Theme.textTertiary
                Accessible.name: qsTr("Dismiss default player prompt")
                onClicked: root.dismissDefaultBannerRequested()
                background: Rectangle {
                    radius: Metrics.radiusControl
                    color: dismissBannerBtn.hovered ? Theme.bgControlHover : "transparent"
                }
            }
        }
    }
}
