import QtQuick
import QtQuick.Controls as Controls
import ".."

/* Resizable sidebar slot. Panels are supplied as Component values by the host. */
Rectangle {
    id: sidebar
    property string edge: "right"
    property var tabs: []
    property int currentIndex: 0
    property bool opened: false
    property int panelWidth: Metrics.sidebarWidth
    property var mainWindow: null
    signal closeRequested()

    width: opened ? panelWidth : 0
    y: Metrics.titleBarHeight
    height: Math.max(0, (mainWindow ? mainWindow.height : 600) - y
                       - ((mainWindow && mainWindow.controlsShown) ? Metrics.oscHeight + Metrics.oscBottomMargin : 0))
    x: edge === "right" ? (mainWindow ? mainWindow.width : 960) - width : 0
    clip: true
    color: Theme.bgPanel
    border.width: Metrics.hairline
    border.color: Theme.stroke
    visible: width > 0

    Behavior on width {
        enabled: !(mainWindow && mainWindow.reduceEffects)
        NumberAnimation { duration: Metrics.sidebarMs; easing.type: Easing.OutCubic }
    }

    Column {
        anchors.fill: parent
        TabBar {
            width: parent.width
            model: sidebar.tabs.map(function(tab) { return tab.label })
            currentIndex: sidebar.currentIndex
            onActivated: sidebar.currentIndex = index
        }
        Loader {
            width: parent.width
            height: parent.height - Metrics.sidebarHeaderHeight
            sourceComponent: sidebar.tabs.length > sidebar.currentIndex
                ? sidebar.tabs[sidebar.currentIndex].panel : null
        }
    }

    // Inner-edge resize handle, 6 px hit area.
    MouseArea {
        width: Metrics.resizeHitArea
        height: parent.height
        x: sidebar.edge === "right" ? 0 : parent.width - width
        cursorShape: Qt.SizeHorCursor
        enabled: sidebar.opened
        property real startX: 0
        property int startWidth: 0
        onPressed: function(mouse) {
            startX = mouseX
            startWidth = sidebar.panelWidth
            mouse.accepted = true
        }
        onMouseXChanged: function(mouse) {
            if (!pressed) return
            const delta = sidebar.edge === "right" ? (startX - mouseX) : (mouseX - startX)
            const max = Math.max(Metrics.sidebarMinWidth,
                                 (mainWindow ? mainWindow.width : 960) * Metrics.sidebarMaxRatio)
            sidebar.panelWidth = Math.max(Metrics.sidebarMinWidth, Math.min(max, startWidth + delta))
        }
    }
}
