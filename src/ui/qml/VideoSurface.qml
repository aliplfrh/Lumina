import QtQuick
import Lumina 1.0

/* Real playback uses the libmpv FBO item. Preview harnesses use a synthetic
   moving test pattern so every surface can be screenshotted without media. */
Item {
    id: surface
    readonly property bool previewMode: typeof PreviewMode !== "undefined" && PreviewMode

    Loader {
        anchors.fill: parent
        sourceComponent: surface.previewMode ? previewComponent : playerComponent
    }

    Component {
        id: playerComponent
        MpvRenderItem {
            objectName: "videoSurface"
            anchors.fill: parent
        }
    }

    Component {
        id: previewComponent
        Rectangle {
            objectName: "videoSurface"
            anchors.fill: parent
            color: "#000000"
            Row {
                anchors.fill: parent
                Repeater {
                    model: ["#E62030", "#20C050", "#F0D020", "#2060E0", "#E030C0", "#20C0E0"]
                    delegate: Rectangle {
                        width: parent.width / 6
                        height: parent.height
                        color: modelData
                    }
                }
            }
            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.strokeStyle = "rgba(255,255,255,0.75)"
                    ctx.lineWidth = 3
                    ctx.beginPath()
                    ctx.moveTo(0, height * 0.65)
                    ctx.bezierCurveTo(width * 0.3, height * 0.25, width * 0.6, height * 0.9, width, height * 0.45)
                    ctx.stroke()
                }
                Component.onCompleted: requestPaint()
            }
            Text {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 8
                text: "00:00:08.000    120"
                color: "#FF4030"
                font.family: "Cascadia Mono"
                font.pixelSize: 12
                font.bold: true
            }
        }
    }
}
