import QtQuick
import ".."

Text {
    id: header
    property string title: ""
    property bool upper: true
    text: upper ? title.toUpperCase() : title
    color: Theme.textTertiary
    font.family: Metrics.fontFamily
    font.pixelSize: Metrics.fontSection
    font.weight: Font.DemiBold
    font.letterSpacing: Metrics.sectionLetterSpacing
    Accessible.role: Accessible.Heading
    Accessible.name: text
}
