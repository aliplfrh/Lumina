import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Text button in three tones: "normal", "accent" (the one primary action on a
   page) and "danger" (destructive; the caller confirms). */
Controls.Button {
    id: control
    property string tone: "normal"
    property string glyph: ""

    implicitHeight: Metrics.hitSmall
    leftPadding: Metrics.space3
    rightPadding: Metrics.space3
    font.pixelSize: Metrics.fontBody
    focusPolicy: Qt.StrongFocus
    Accessible.name: text

    readonly property color fill: tone === "accent" ? Theme.accent
                                : tone === "danger" ? Qt.rgba(1, 0.27, 0.23, 0.16)
                                : Theme.bgControl
    readonly property color ink: tone === "accent" ? "#FFFFFF"
                               : tone === "danger" ? Theme.danger
                               : Theme.textPrimary

    contentItem: Row {
        spacing: Metrics.space1 + 2
        Image {
            visible: control.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: control.glyph !== "" ? "qrc:/icons/" + control.glyph + ".svg" : ""
            sourceSize: Qt.size(14, 14)
            width: 14
            height: 14
            opacity: 0.85
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: control.text
            font: control.font
            color: control.ink
            opacity: control.enabled ? 1 : 0.4
        }
    }

    background: Rectangle {
        radius: Metrics.radiusControl
        color: control.fill
        border.width: control.visualFocus ? Metrics.focusRing : Metrics.hairline
        border.color: control.visualFocus ? Theme.accent
                    : control.tone === "accent" ? "transparent" : Theme.stroke
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "#FFFFFF"
            opacity: !control.enabled ? 0 : control.down ? 0.12 : control.hovered ? 0.06 : 0
        }
    }
}
