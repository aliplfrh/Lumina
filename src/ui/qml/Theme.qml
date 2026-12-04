pragma Singleton
import QtQuick

QtObject {
    readonly property color windowBg: "#000000"
    readonly property color oscBg: Qt.rgba(28 / 255, 28 / 255, 30 / 255, 0.55)
    readonly property color oscBorder: Qt.rgba(1, 1, 1, 0.08)
    readonly property color text: "#EDEDED"
    readonly property color secondaryText: "#D0D0D0"
    readonly property color mutedText: "#9A9AA1"
    readonly property color accent: "#B5A0FF"
    readonly property int oscRadius: 12
    readonly property int oscHeight: 76
    readonly property int oscMinWidth: 380
    readonly property int oscMaxWidth: 560
    readonly property real oscWidthRatio: 0.76
    readonly property int oscBottomMargin: 24
    readonly property int oscPadding: 14
    readonly property int oscBlurRadius: 40
    readonly property int blurDownsample: 4
    readonly property string fontFamily: "Segoe UI Variable Text"
}
