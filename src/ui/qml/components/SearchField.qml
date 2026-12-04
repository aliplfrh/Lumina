import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.TextField {
    id: field
    property string label: qsTr("Search")

    implicitHeight: Metrics.hitMedium
    leftPadding: Metrics.space8
    rightPadding: Metrics.space2
    placeholderText: label
    color: Theme.textPrimary
    placeholderTextColor: Theme.textTertiary
    selectionColor: Theme.highlight
    font.pixelSize: Metrics.fontBody

    Accessible.name: label

    Image {
        x: Metrics.space2
        anchors.verticalCenter: parent.verticalCenter
        source: "qrc:/icons/search.svg"
        sourceSize: Qt.size(Metrics.iconSize, Metrics.iconSize)
        width: Metrics.iconSize
        height: Metrics.iconSize
        opacity: 0.65
    }
    background: Rectangle {
        radius: Metrics.radiusControl
        color: Theme.bgControl
        border.width: field.activeFocus ? Metrics.focusRing : Metrics.hairline
        border.color: field.activeFocus ? Theme.accent : Theme.stroke
    }
}
