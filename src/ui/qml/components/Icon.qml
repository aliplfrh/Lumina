import QtQuick

/* Thin wrapper around the original SVG set. Glyphs are drawn in white and
   tinted by the owning control through opacity; no Apple assets are used. */
Image {
    id: icon
    property string glyph: "play"
    property int glyphSize: Metrics.iconSize
    property color color: Theme.textPrimary
    source: "qrc:/icons/" + glyph + ".svg"
    sourceSize: Qt.size(glyphSize, glyphSize)
    width: glyphSize
    height: glyphSize
    fillMode: Image.PreserveAspectFit
    smooth: true
    opacity: color.a
}
