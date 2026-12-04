pragma Singleton
import QtQuick

QtObject {
    readonly property color windowBg: "#000000"
    readonly property color titleBarBg: "#2C2C2E"
    readonly property color titleText: "#E6E6E8"
    readonly property int titleBarHeight: 36
    readonly property int windowRadius: 14
    readonly property color oscBg: Qt.rgba(28 / 255, 28 / 255, 30 / 255, 0.78)
    readonly property color oscBorder: Qt.rgba(1, 1, 1, 0.10)
    readonly property color text: "#EDEDED"
    readonly property color secondaryText: "#C5C5CA"
    readonly property color mutedText: "#939398"
    readonly property color iconColor: "#C6C6CC"
    readonly property color iconHover: "#FFFFFF"
    readonly property color iconDisabled: "#626268"
    readonly property color track: Qt.rgba(1, 1, 1, 0.21)
    readonly property color elapsed: "#BDBDC3"
    readonly property color hoverBg: Qt.rgba(1, 1, 1, 0.08)
    readonly property color menuBg: "#29292C"
    readonly property int oscRadius: 12
    readonly property int oscHeight: 76
    readonly property int oscMinWidth: 420
    readonly property int oscMaxWidth: 560
    readonly property real oscWidthRatio: 0.76
    readonly property int oscBottomMargin: 72
    readonly property int oscPadding: 14
    readonly property int oscBlurRadius: 40
    readonly property int blurDownsample: 4
    readonly property int iconSize: 16
    readonly property int fadeMs: 250
    readonly property int autoHideMs: 2500
    readonly property string fontFamily: "Segoe UI Variable Text"
}
