import QtQuick
import "qrc:/qml/windows" as Windows

/* Preview the Settings window on the Utilities page, so the default app
   state can be screenshotted without clicking. */
Windows.SettingsWindow {
    visible: true
    initialTab: "utilities"
}
