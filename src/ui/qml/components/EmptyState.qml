import QtQuick
import ".."

Column {
    id: state
    property string glyph: "playlist"
    property string title: qsTr("Nothing here")
    property string message: ""
    spacing: Metrics.space2
    anchors.centerIn: parent

    Image {
        anchors.horizontalCenter: parent.horizontalCenter
        source: "qrc:/icons/" + state.glyph + ".svg"
        sourceSize: Qt.size(Metrics.iconSize24, Metrics.iconSize24)
        width: Metrics.iconSize24
        height: Metrics.iconSize24
        opacity: 0.5
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: state.title
        color: Theme.textSecondary
        font.pixelSize: Metrics.fontBody
        font.weight: Font.DemiBold
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: state.message !== ""
        text: state.message
        color: Theme.textTertiary
        font.pixelSize: Metrics.fontSmall
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        width: Math.min(240, parent.width)
    }
}
