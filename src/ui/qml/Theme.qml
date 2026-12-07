pragma Singleton
import QtQuick

/* All colour tokens from UI-PRD section 2.1. Light tokens exist so the
   appearance can be swapped in v2; only Dark is shipped and verified. */
QtObject {
    id: theme

    property bool useLight: false

    readonly property QtObject dark: QtObject {
        readonly property color bgWindow: "#000000"
        readonly property color bgWindowSecondary: "#1E1E1E"
        readonly property color bgPanel: Qt.rgba(30 / 255, 30 / 255, 32 / 255, 0.72)
        readonly property color bgOSC: Qt.rgba(28 / 255, 28 / 255, 30 / 255, 0.55)
        readonly property color bgTitleBar: Qt.rgba(40 / 255, 40 / 255, 42 / 255, 0.80)
        readonly property color bgControl: Qt.rgba(1, 1, 1, 0.08)
        readonly property color bgControlHover: Qt.rgba(1, 1, 1, 0.14)
        readonly property color bgControlPressed: Qt.rgba(1, 1, 1, 0.20)
        readonly property color stroke: Qt.rgba(1, 1, 1, 0.08)
        readonly property color textPrimary: "#F2F2F2"
        readonly property color textSecondary: "#B8B8BC"
        readonly property color textTertiary: "#8A8A90"
        readonly property color accent: "#0A84FF"
        readonly property color danger: "#FF453A"
        readonly property color shadowWindow: Qt.rgba(0, 0, 0, 0.5)
        readonly property color menu: "#29292C"
        readonly property color bgSidebar: "#191919"
        readonly property color bgCard: Qt.rgba(1, 1, 1, 0.045)
        readonly property color separator: Qt.rgba(1, 1, 1, 0.07)
        readonly property color warning: "#FFB340"
        readonly property color warningBg: Qt.rgba(1, 0.70, 0.25, 0.10)
        readonly property color warningStroke: Qt.rgba(1, 0.70, 0.25, 0.32)
    }

    readonly property QtObject light: QtObject {
        readonly property color bgWindow: "#000000"
        readonly property color bgWindowSecondary: "#F2F2F7"
        readonly property color bgPanel: Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.78)
        readonly property color bgOSC: Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.62)
        readonly property color bgTitleBar: Qt.rgba(245 / 255, 245 / 255, 247 / 255, 0.82)
        readonly property color bgControl: Qt.rgba(0, 0, 0, 0.06)
        readonly property color bgControlHover: Qt.rgba(0, 0, 0, 0.11)
        readonly property color bgControlPressed: Qt.rgba(0, 0, 0, 0.16)
        readonly property color stroke: Qt.rgba(0, 0, 0, 0.10)
        readonly property color textPrimary: "#161618"
        readonly property color textSecondary: "#4A4A50"
        readonly property color textTertiary: "#6E6E76"
        readonly property color accent: "#0078D4"
        readonly property color danger: "#C42B1C"
        readonly property color shadowWindow: Qt.rgba(0, 0, 0, 0.28)
        readonly property color menu: "#FFFFFF"
        readonly property color bgSidebar: "#E9E9EE"
        readonly property color bgCard: Qt.rgba(1, 1, 1, 0.80)
        readonly property color separator: Qt.rgba(0, 0, 0, 0.08)
        readonly property color warning: "#B25E00"
        readonly property color warningBg: Qt.rgba(1, 0.62, 0.10, 0.12)
        readonly property color warningStroke: Qt.rgba(0.70, 0.37, 0, 0.35)
    }

    readonly property QtObject c: useLight ? light : dark

    readonly property color bgWindow: c.bgWindow
    readonly property color bgWindowSecondary: c.bgWindowSecondary
    readonly property color bgPanel: c.bgPanel
    readonly property color bgOSC: c.bgOSC
    readonly property color bgTitleBar: c.bgTitleBar
    readonly property color bgControl: c.bgControl
    readonly property color bgControlHover: c.bgControlHover
    readonly property color bgControlPressed: c.bgControlPressed
    readonly property color stroke: c.stroke
    readonly property color textPrimary: c.textPrimary
    readonly property color textSecondary: c.textSecondary
    readonly property color textTertiary: c.textTertiary
    readonly property color accent: c.accent
    readonly property color danger: c.danger
    readonly property color shadowWindow: c.shadowWindow
    readonly property color bgSidebar: c.bgSidebar
    readonly property color bgCard: c.bgCard
    readonly property color separator: c.separator
    readonly property color warning: c.warning
    readonly property color warningBg: c.warningBg
    readonly property color warningStroke: c.warningStroke

    // Compatibility aliases used by earlier components.
    readonly property string fontFamily: Metrics.fontFamily
    readonly property color windowBg: bgWindow
    readonly property color titleBarBg: "#2C2C2E"
    readonly property color titleText: textPrimary
    readonly property color oscBg: bgOSC
    readonly property color oscBorder: stroke
    readonly property color text: textPrimary
    readonly property color secondaryText: textSecondary
    readonly property color mutedText: textTertiary
    readonly property color iconColor: textSecondary
    readonly property color iconHover: textPrimary
    readonly property color iconDisabled: Qt.rgba(1, 1, 1, 0.25)
    readonly property color track: Qt.rgba(1, 1, 1, 0.21)
    readonly property color elapsed: textSecondary
    readonly property color hoverBg: bgControlHover
    readonly property color menuBg: c.menu
    readonly property color highlight: accent
}
