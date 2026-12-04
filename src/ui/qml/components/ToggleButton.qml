import QtQuick
import ".."

IconButton {
    id: toggle
    checkable: true
    property alias toggled: toggle.checked

    onToggled: {
        if (label) {
            // Keeps screen readers in sync with the visual state.
            Accessible.checked = checked
        }
    }
}
