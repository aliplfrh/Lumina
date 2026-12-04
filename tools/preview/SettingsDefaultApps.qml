import QtQuick
import "qrc:/qml/windows" as Windows

/* Preview the Settings window with the Default apps tab selected, so the
   association state can be screenshotted without clicking. */
Windows.SettingsWindow {
    visible: true
    width: 900
    height: 640
    initialTab: 4
}
