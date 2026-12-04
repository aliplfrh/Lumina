pragma Singleton
import QtQuick

/* Settings that several surfaces must agree on. Values here are the source of
   truth; Settings > Interface and the Layout pane edit them. Persistence is
   deliberately out of scope for the UI preview track. */
QtObject {
    /* How the window is sized when a file is opened:
       "fit"   - video's native size scaled to fit the work area budget
       "keep"  - keep the current window size
       "screen"- fill the work area budget regardless of native size. */
    property string resizeOnOpen: "fit"
    property bool animateWindowResize: true
    property bool lockAspect: true

    /* Fraction of the screen work area the opened window may occupy. */
    readonly property real fitRatio: 0.8
}