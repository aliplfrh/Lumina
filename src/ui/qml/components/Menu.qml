import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Rounded menu with the shared palette. Blur is optional because popups cannot
   reliably sample the video frame; Reduce-effects uses a solid fill. */
Controls.Menu {
    id: menu
    padding: Metrics.space1
    implicitWidth: 220
    palette.text: Theme.textPrimary
    palette.windowText: Theme.textPrimary
    palette.buttonText: Theme.textPrimary
    palette.highlight: Theme.highlight
    palette.highlightedText: Theme.textPrimary
    font.family: Metrics.fontFamily
    font.pixelSize: Metrics.fontBody

    background: Rectangle {
        color: Theme.menuBg
        radius: Metrics.radiusPanel
        border.width: Metrics.hairline
        border.color: Theme.stroke
        layer.enabled: true
    }
}
