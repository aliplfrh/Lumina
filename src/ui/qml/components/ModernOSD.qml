import QtQuick
import QtQuick.Layouts
import ".."

/* Single unified modern OSD pill for volume, mute, seek, speed, and playback feedback.
   Always cleanly positioned below the title bar and synchronized with Player state. */
Item {
    id: osd
    property string kind: "info"
    property string text: ""
    property real value: -1
    property real maxValue: 100
    property bool active: false
    property bool reduceEffects: false

    readonly property bool isVolume: kind === "volume" || kind === "mute"
    readonly property bool isSeek: kind === "seek-forward" || kind === "seek-back"
    readonly property bool hasBar: (isVolume || isSeek) && maxValue > 0 && value >= 0
    readonly property bool isMuted: (kind === "mute" && value <= 0) || (isVolume && value <= 0)
    readonly property bool isBoosted: isVolume && value > 100
    readonly property real fillRatio: hasBar ? Math.max(0, Math.min(1, value / maxValue)) : 0

    readonly property string iconSource: {
        if (isVolume) {
            if (isMuted) return "qrc:/icons/muted.svg"
            if (value < 34) return "qrc:/icons/volume1.svg"
            if (value < 68) return "qrc:/icons/volume2.svg"
            return "qrc:/icons/volume3.svg"
        }
        if (kind === "seek-forward") return "qrc:/icons/forward.svg"
        if (kind === "seek-back") return "qrc:/icons/rewind.svg"
        if (kind === "speed") return "qrc:/icons/sliders.svg"
        if (kind === "screenshot") return "qrc:/icons/screenshot.svg"
        return "qrc:/icons/info.svg"
    }

    implicitWidth: Math.min(360, Math.max(hasBar ? 204 : 116, row.implicitWidth + 28))
    implicitHeight: 40
    width: implicitWidth
    height: implicitHeight

    opacity: active ? 1 : 0
    scale: active || reduceEffects ? 1.0 : 0.95
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: osd.reduceEffects ? 0 : (osd.active ? Metrics.toastInMs : Metrics.toastOutMs)
            easing.type: Easing.OutCubic
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: osd.reduceEffects ? 0 : 140
            easing.type: Easing.OutCubic
        }
    }

    // Soft outer halo for depth over bright video scenes
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: height / 2
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.45)
    }

    // Frosted dark glass pill
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(22 / 255, 22 / 255, 25 / 255, osd.reduceEffects ? 0.96 : 0.86)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        RowLayout {
            id: row
            anchors.centerIn: parent
            width: Math.min(parent.width - 28, implicitWidth)
            spacing: 10

            Image {
                Layout.alignment: Qt.AlignVCenter
                source: osd.iconSource
                sourceSize: Qt.size(18, 18)
                width: 17
                height: 17
                opacity: osd.isMuted ? 0.55 : 0.92
            }

            // Modern progress bar for volume & seek
            Item {
                visible: osd.hasBar
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 112
                implicitHeight: 10

                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 5
                    radius: 2.5
                    color: Qt.rgba(1, 1, 1, 0.16)

                    Rectangle {
                        width: osd.fillRatio * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: osd.isMuted ? Theme.textTertiary
                             : osd.isBoosted ? Theme.warning
                             : Theme.accent

                        Behavior on width {
                            enabled: !osd.reduceEffects
                            NumberAnimation { duration: 60; easing.type: Easing.OutCubic }
                        }
                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }
                    }

                    // 100% reference tick when volume boost (>100%) is enabled
                    Rectangle {
                        visible: osd.isVolume && osd.maxValue > 100
                        x: Math.round((100 / osd.maxValue) * parent.width)
                        y: -1
                        width: 1
                        height: parent.height + 2
                        color: Qt.rgba(1, 1, 1, 0.45)
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                Layout.minimumWidth: osd.hasBar ? 38 : 0
                Layout.maximumWidth: 280
                text: osd.text
                color: osd.isMuted ? Theme.textSecondary : Theme.textPrimary
                font.pixelSize: osd.hasBar ? Metrics.fontBody : Metrics.fontBody
                font.weight: osd.hasBar ? Font.DemiBold : Font.Medium
                font.features: { "tnum": 1 }
                horizontalAlignment: osd.hasBar ? Text.AlignRight : Text.AlignLeft
                elide: Text.ElideRight
            }
        }
    }
}
