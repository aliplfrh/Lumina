import QtQuick
import QtQuick.Controls as Controls
import ".."

Rectangle {
    id: control
    property var model: []
    property int currentIndex: 0
    property bool iconsOnly: false
    signal activated(int index)

    onModelChanged: if (currentIndex >= model.length) currentIndex = 0

    height: Metrics.hitMedium
    radius: Metrics.radiusControl
    color: Theme.bgControl
    border.width: Metrics.hairline
    border.color: Theme.stroke

    Row {
        anchors.fill: parent
        anchors.margins: Metrics.hairline
        Repeater {
            model: control.model
            delegate: Controls.ToolButton {
                id: segment
                required property var modelData
                required property int index
                width: (control.width - Metrics.space1) / Math.max(1, control.model.length)
                height: control.height - Metrics.space1
                text: typeof modelData === "string" ? modelData
                      : modelData.label || modelData.title || ""
                display: control.iconsOnly || typeof modelData !== "string" && modelData.glyph
                         ? Controls.AbstractButton.IconOnly : Controls.AbstractButton.TextOnly
                icon.source: typeof modelData === "string" || !modelData.glyph ? ""
                             : "qrc:/icons/" + modelData.glyph + ".svg"
                icon.width: Metrics.iconSize
                icon.height: Metrics.iconSize
                icon.color: segment.checked ? Theme.textPrimary : Theme.textSecondary
                checkable: true
                checked: index === control.currentIndex
                onClicked: {
                    control.currentIndex = index
                    control.activated(index)
                }
                Accessible.name: text || modelData.glyph || qsTr("Option %1").arg(index + 1)
                background: Rectangle {
                    radius: Metrics.radiusControl - Metrics.hairline
                    color: segment.checked ? Theme.bgControlPressed
                         : segment.hovered ? Theme.bgControlHover : "transparent"
                }
            }
        }
    }
}
