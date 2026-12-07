import QtQuick
import QtQuick.Layouts
import ".."
import "../components"

PrefPage {
    id: page
    property var prefs
    title: qsTr("Video")

    PrefSection {
        title: qsTr("Decoding")
        PrefRow {
            label: qsTr("Hardware decoding")
            caption: qsTr("Offload video decoding to the GPU for lower CPU usage and power draw")
            keywords: "hwdec hardware decoding gpu d3d11va software cpu"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("Hardware decoding")
                model: [
                    { value: "auto-safe", label: qsTr("Auto (safe)") },
                    { value: "d3d11va", label: qsTr("Direct3D 11 native") },
                    { value: "d3d11va-copy", label: qsTr("Direct3D 11 copy") },
                    { value: "no", label: qsTr("Software (disabled)") }
                ]
                currentValue: page.prefs ? page.prefs.hwdec : "auto-safe"
                onActivated: value => { if (page.prefs) page.prefs.hwdec = value }
            }
        }
    }

    PrefSection {
        title: qsTr("Playback quality")
        PrefRow {
            label: qsTr("Deinterlacing")
            caption: qsTr("Remove combing artefacts on interlaced broadcast and DVD footage")
            keywords: "deinterlace interlaced dvd broadcast combing"
            SegmentedControl {
                width: Metrics.settingsControlWidth
                model: [qsTr("Auto"), qsTr("On"), qsTr("Off")]
                Binding on currentIndex {
                    value: Math.max(0, ["auto", "yes", "no"].indexOf(page.prefs ? page.prefs.deinterlace : "auto"))
                }
                onActivated: index => {
                    if (page.prefs)
                        page.prefs.deinterlace = ["auto", "yes", "no"][index]
                }
            }
        }
        PrefRow {
            label: qsTr("Video sync")
            caption: qsTr("Display resample matches frame pacing to your monitor refresh rate")
            keywords: "video sync audio clock display resample judder refresh rate"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("Video sync")
                model: [
                    { value: "audio", label: qsTr("Audio clock") },
                    { value: "display-resample", label: qsTr("Display resample") }
                ]
                currentValue: page.prefs ? page.prefs.videoSync : "audio"
                onActivated: value => { if (page.prefs) page.prefs.videoSync = value }
            }
        }
        PrefRow {
            label: qsTr("Temporal interpolation")
            caption: qsTr("Blend frames to reduce judder on non-multiple refresh rates; requires Display resample")
            keywords: "interpolation smooth motion judder tscale"
            Switch {
                checked: page.prefs ? page.prefs.interpolation : false
                onToggled: if (page.prefs) page.prefs.interpolation = checked
            }
        }
        PrefRow {
            label: qsTr("HDR tone mapping")
            caption: qsTr("How high dynamic range video is mapped for standard displays")
            keywords: "hdr tone mapping bt.2446a hable reinhard clip color"
            PopUpButton {
                width: Metrics.settingsControlWidth
                label: qsTr("HDR tone mapping")
                model: [
                    { value: "auto", label: qsTr("Auto") },
                    { value: "bt.2446a", label: qsTr("BT.2446a") },
                    { value: "hable", label: qsTr("Hable") },
                    { value: "reinhard", label: qsTr("Reinhard") },
                    { value: "clip", label: qsTr("Clip") }
                ]
                currentValue: page.prefs ? page.prefs.toneMapping : "auto"
                onActivated: value => { if (page.prefs) page.prefs.toneMapping = value }
            }
        }
    }
}
