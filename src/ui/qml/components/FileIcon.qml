import QtQuick
import ".."

/* GPL-3.0 IINA document icons, used with attribution in LICENSES/. */
Item {
    id: icon
    property string fileName: ""
    property int iconSize: 32

    readonly property string extension: {
        const parts = fileName.toLowerCase().split(".")
        return parts.length > 1 ? parts[parts.length - 1] : ""
    }
    readonly property string iconName: {
        const video = ["3gp", "asf", "avi", "flv", "gif", "mkv", "mp4", "rm", "ts", "webm", "wmv"]
        const audio = ["aac", "flac", "m4a", "mp3", "ogg", "wav"]
        const otherAudio = ["aiff", "opus", "wma", "ape"]
        const otherVideo = ["m4v", "mov", "mpeg", "mpg", "vob"]
        if (extension === "m3u" || extension === "m3u8" || extension === "list") return "doc_list"
        if (extension === "plugin") return "doc_plugin"
        if (video.indexOf(extension) >= 0) return "doc_" + extension
        if (audio.indexOf(extension) >= 0) return "doc_" + extension
        if (otherAudio.indexOf(extension) >= 0) return "doc_other_a"
        if (otherVideo.indexOf(extension) >= 0) return "doc_other_v"
        return "doc_other_v"
    }

    width: iconSize
    height: iconSize

    readonly property int assetSize: iconSize <= 16 ? 16 : 32

    Image {
        anchors.fill: parent
        source: "qrc:/icons/doc/" + icon.iconName + "-" + icon.assetSize + "x" + icon.assetSize + ".png"
        sourceSize: Qt.size(icon.assetSize, icon.assetSize)
        fillMode: Image.PreserveAspectFit
        smooth: true
    }
}
