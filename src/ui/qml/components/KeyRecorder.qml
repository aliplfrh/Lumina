import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Click, press a key combination, then press Enter to commit. */
Controls.Button {
    id: recorder
    property string binding: ""
    property string label: qsTr("Key binding")
    signal captured(string binding)
    signal conflict(string binding)

    width: 170
    implicitHeight: Metrics.hitMedium
    text: recording ? qsTr("Press keys…") : (binding || qsTr("Unassigned"))
    font.pixelSize: Metrics.fontSmall

    Accessible.name: label + ": " + text

    property bool recording: false

    onClicked: {
        recording = true
        recorder.forceActiveFocus()
    }
    onRecordingChanged: if (recording) captureTimer.start(); else captureTimer.stop()
    Timer { id: captureTimer; interval: 5000; onTriggered: recorder.recording = false }

    Keys.onPressed: function(event) {
        if (!recorder.recording) return
        event.accepted = true
        if (event.key === Qt.Key_Escape) {
            recorder.recording = false
            return
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (pending) {
                recorder.binding = pending
                recorder.captured(pending)
                pending = ""
            }
            recorder.recording = false
            return
        }
        let name = event.text
        if (!name || name.length === 0)
            name = "Key" + event.key
        let prefix = ""
        if (event.modifiers & Qt.ControlModifier) prefix += "Ctrl+"
        if (event.modifiers & Qt.AltModifier) prefix += "Alt+"
        if (event.modifiers & Qt.ShiftModifier) prefix += "Shift+"
        pending = prefix + name
        recorder.text = pending + " ↵"
    }

    property string pending: ""

    background: Rectangle {
        radius: Metrics.radiusControl
        color: recorder.recording ? Theme.bgControlPressed
             : recorder.hovered ? Theme.bgControlHover : Theme.bgControl
        border.width: recorder.activeFocus ? Metrics.focusRing : Metrics.hairline
        border.color: recorder.activeFocus ? Theme.accent : Theme.stroke
    }
}
