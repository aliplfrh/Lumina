import QtQuick
import QtQuick.Controls as Controls
import ".."

Rectangle {
    id: control
    property real value: 0
    property real step: 1
    property real from: -1000000
    property real to: 1000000
    property int decimals: 0
    property string suffix: ""
    property string label: ""
    signal changed(real value)

    function setBounded(next) {
        const bounded = Math.max(control.from, Math.min(control.to, next))
        control.value = bounded
        control.changed(bounded)
    }

    implicitWidth: 132
    implicitHeight: Metrics.hitMedium
    radius: Metrics.radiusControl
    color: Theme.bgControl
    border.width: Metrics.hairline
    border.color: Theme.stroke

    Row {
        anchors.fill: parent
        IconButton {
            glyph: "minus"
            label: qsTr("Decrease")
            useCompactHitArea: true
            onClicked: control.setBounded(control.value - control.step)
        }
        Text {
            width: 62
            anchors.verticalCenter: parent.verticalCenter
            text: control.value.toFixed(control.decimals) + control.suffix
            color: Theme.textPrimary
            font.pixelSize: Metrics.fontBody
            horizontalAlignment: Text.AlignHCenter
            font.features: { "tnum": 1 }
            Accessible.name: control.label
            Accessible.role: Accessible.StaticText
        }
        IconButton {
            glyph: "add"
            label: qsTr("Increase")
            useCompactHitArea: true
            onClicked: control.setBounded(control.value + control.step)
        }
    }
}
