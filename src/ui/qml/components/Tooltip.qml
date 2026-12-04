import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.Popup {
    id: tip
    property alias text: label.text
    property int delay: 500
    property bool requested: false
    padding: Metrics.space2
    focus: false

    onRequestedChanged: {
        if (requested) showTimer.start()
        else { showTimer.stop(); tip.close() }
    }

    Timer {
        id: showTimer
        interval: tip.delay
        onTriggered: tip.open()
    }
    contentItem: Text {
        id: label
        color: Theme.textPrimary
        font.pixelSize: Metrics.fontSmall
        wrapMode: Text.Wrap
        width: Math.min(260, implicitWidth)
    }
    background: Rectangle {
        color: Theme.menuBg
        radius: Metrics.radiusTooltip
        border.width: Metrics.hairline
        border.color: Theme.stroke
        layer.enabled: true
    }
}
