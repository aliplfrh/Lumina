pragma Singleton
import QtQuick

/* All non-colour visual values from UI-PRD sections 2.2-2.6 and 4.
   Components must use these tokens instead of local magic numbers. */
QtObject {
    // Base spacing scale: 4, 8, 12, 16, 24, 32.
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space6: 24
    readonly property int space8: 32

    // Radii.
    readonly property int radiusControl: 6
    readonly property int radiusPanel: 12
    readonly property int radiusWindow: 8
    readonly property int radiusOSC: 12
    readonly property int radiusTooltip: 6
    readonly property int radiusChip: 999
    readonly property int radiusArtwork: 8

    // Typography (macOS-like SF Pro when installed, bundled Inter otherwise).
    readonly property string fontFamily: typeof AppInfo !== "undefined" && AppInfo.uiFontFamily
                                         ? AppInfo.uiFontFamily : "Inter"
    readonly property string fontMono: "Cascadia Mono"
    readonly property int fontTitle: 13
    readonly property int fontSection: 11
    readonly property int fontBody: 12
    readonly property int fontSmall: 11
    readonly property int fontCaption: 10
    readonly property int fontOSD: 24
    readonly property int fontTime: 11
    readonly property real lineHeight: 1.3
    readonly property real sectionLetterSpacing: 0.5

    // Window and chrome.
    readonly property int titleBarHeight: 32
    readonly property int dockedOscHeight: 56
    readonly property int minWindowWidth: 320
    readonly property int minWindowHeight: 180
    readonly property int windowRadius: 14
    readonly property int captionButtonWidth: 30
    readonly property int captionButtonHeight: 32

    // Floating OSC.
    readonly property int oscHeight: 76
    readonly property int oscMinWidth: 380
    readonly property int oscMaxWidth: 560
    readonly property real oscWidthRatio: 0.76
    readonly property int oscBottomMargin: 24
    readonly property int oscMinBottomMargin: 12
    readonly property int oscTopMargin: 24
    readonly property int oscPadding: 14
    readonly property int oscBlurRadius: 40
    readonly property int oscRow1Height: 32
    readonly property int oscRow2Height: 20
    readonly property int oscRowGap: 8
    readonly property int oscToolbarGap: 12
    readonly property int oscDockHeight: 56

    // Controls and hit targets.
    readonly property int hitSmall: 28
    readonly property int hitMedium: 32
    readonly property int hitLarge: 44
    readonly property int controlHeight: 28
    readonly property int sliderTrack: 3
    readonly property int sliderKnob: 12
    readonly property int seekKnobWidth: 2
    readonly property int seekKnobHoverWidth: 3
    readonly property int seekKnobHeight: 12
    readonly property int seekKnobHoverHeight: 16
    readonly property int seekChapterGap: 2
    readonly property int volumeWidth: 64
    readonly property int volumeBoostMax: 130
    readonly property int timeLabelMinWidth: 44
    readonly property int iconSize: 16
    readonly property int iconSize20: 20
    readonly property int iconSize24: 24
    readonly property int playGlyphSize: 28
    readonly property int skipGlyphSize: 28
    readonly property int focusRing: 2
    readonly property int focusOffset: 2
    readonly property int hairline: 1
    readonly property int resizeHitArea: 6

    // Sidebars.
    readonly property int sidebarWidth: 320
    readonly property int sidebarMinWidth: 240
    readonly property real sidebarMaxRatio: 0.5
    readonly property int sidebarHeaderHeight: 36
    readonly property int sidebarRowHeight: 36
    readonly property int sidebarFooterHeight: 40

    // Welcome and auxiliary windows.
    readonly property int welcomeWidth: 640
    readonly property int welcomeHeight: 400
    readonly property int welcomeLogo: 96
    readonly property int welcomeColumn: 280
    readonly property int welcomeRow: 44
    readonly property int historyWidth: 720
    readonly property int historyHeight: 500
    readonly property int settingsWidth: 860
    readonly property int settingsHeight: 640
    readonly property int settingsSidebarWidth: 200
    readonly property int settingsSidebarRow: 30
    readonly property int settingsPagePadding: 28
    readonly property int settingsRowMinHeight: 44
    readonly property int settingsRowPadding: 14
    readonly property int settingsControlWidth: 220
    readonly property int settingsCardRadius: 10
    readonly property int fontPageTitle: 20
    readonly property int musicWidth: 340
    readonly property int musicHeight: 480
    readonly property int pipWidth: 320
    readonly property int pipHeight: 180
    readonly property int openUrlWidth: 480
    readonly property int thumbnailWidth: 160

    // Motion, milliseconds.
    readonly property int fadeInMs: 140
    readonly property int fadeOutMs: 180
    readonly property int sidebarMs: 220
    readonly property int crossFadeMs: 120
    readonly property int hoverMs: 80
    readonly property int pressMs: 80
    readonly property int toastInMs: 110
    readonly property int toastHoldMs: 1000
    readonly property int toastOutMs: 220
    readonly property int windowResizeMs: 180
    readonly property int autoHideMs: 1500
    readonly property int autoHideMinMs: 500
    readonly property int autoHideMaxMs: 10000
    readonly property int doubleClickMs: 220
    readonly property int longPressMs: 500
    readonly property int bufferingDelayMs: 400

    // Scaling and opacity.
    readonly property real pressedScale: 0.94
    readonly property real reducedPanelOpacity: 0.93
    readonly property real minimumTextContrast: 4.5
}
