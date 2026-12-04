import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Seek bar with a tick knob, chapter gaps, hover guide and time tooltip. */
Controls.Slider {
    id: control
    property var chapters: []
    property bool showGuide: guide.hovered
    property real hoverPosition: 0
    property bool dirtySeek: false
    property string label: qsTr("Playback position")

    from: 0
    to: Math.max(Player.duration, 0.01)
    stepSize: 1
    implicitHeight: Metrics.hitMedium
    leftPadding: Metrics.seekKnobWidth
    rightPadding: Metrics.seekKnobWidth
    enabled: Player.duration > 0

    Accessible.name: label
    Accessible.role: Accessible.Slider
    Accessible.description: Player.formatTime(Player.position) + " / " + Player.formatTime(Player.duration)

    Binding { target: control; property: "value"; value: Player.position; when: !control.pressed && !control.dirtySeek }

    onMoved: {
        if (control.pressed) control.dirtySeek = true
        else {
            Player.seek(control.value, true)
            control.dirtySeek = false
        }
    }
    onPressedChanged: {
        if (!control.pressed) {
            Player.seek(control.value, true)
            control.dirtySeek = false
        }
    }

    Timer {
        interval: 45
        running: control.pressed
        repeat: true
        onTriggered: {
            if (control.dirtySeek) {
                Player.seek(control.value, false)
                control.dirtySeek = false
            }
        }
    }

    background: Item {
        x: control.leftPadding
        y: (control.height - Metrics.sliderTrack) / 2
        width: control.availableWidth
        height: Metrics.sliderTrack

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.track
        }
        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: height / 2
            color: Theme.elapsed
        }
        Repeater {
            model: control.chapters
            delegate: Rectangle {
                required property var modelData
                x: (modelData.time / Math.max(Player.duration, 0.01)) * parent.width
                y: 0
                width: Metrics.seekChapterGap
                height: parent.height
                color: Theme.bgPanel
            }
        }
        Rectangle {
            x: Math.max(0, Math.min(parent.width - width, control.hoverPosition * parent.width - width / 2))
            y: -Metrics.space1
            width: Metrics.hairline
            height: parent.height + Metrics.space2
            color: Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.5)
            visible: control.showGuide
        }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * control.availableWidth - width / 2
        y: (control.height - height) / 2
        width: control.pressed || control.hovered ? Metrics.seekKnobHoverWidth : Metrics.seekKnobWidth
        height: control.pressed || control.hovered ? Metrics.seekKnobHoverHeight : Metrics.seekKnobHeight
        radius: Metrics.hairline
        color: Theme.textPrimary
        border.width: control.visualFocus ? Metrics.focusRing : 0
        border.color: Theme.accent
    }
    HoverHandler {
        id: guide
        cursorShape: Qt.PointingHandCursor
        onPointChanged: control.hoverPosition = Math.max(0, Math.min(1,
            (point.position.x - control.leftPadding) / Math.max(1, control.availableWidth)))
    }
    Controls.ToolTip {
        visible: guide.hovered && control.enabled
        delay: 0
        x: Math.max(0, Math.min(control.width - width, guide.point.position.x - width / 2))
        y: -height - Metrics.space1
        contentItem: Text {
            text: Player.formatTime(control.valueAt(control.hoverPosition))
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontSmall
            font.features: { "tnum": 1 }
        }
        background: Rectangle {
            color: Theme.menuBg
            radius: Metrics.radiusTooltip
            border.width: Metrics.hairline
            border.color: Theme.stroke
        }
    }
}
