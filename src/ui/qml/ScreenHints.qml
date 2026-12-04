pragma Singleton
import QtQuick

/* Window-sizing math from UI-PRD S1, kept in one place so the C++ entry point,
   the QML shell and the preview harness all agree.

   - opens at the video's native size scaled to fit 80% of the work area
   - falls back to a sensible default when the video is smaller than the minimum
   - never exceeds the work area, never goes below 320 x 180 */
QtObject {
    readonly property int minimumWidth: 320
    readonly property int minimumHeight: 180
    readonly property int minimumPipWidth: 240
    readonly property int minimumPipHeight: 135

    /* Size in which the *client* rectangle should open, without the chrome the
       shell adds around the video (a docked title bar). */
    function videoFitSize(videoWidth, videoHeight, workWidth, workHeight, ratio) {
        const budgetW = Math.max(minimumWidth, Math.floor(workWidth * (ratio || 0.8)))
        const budgetH = Math.max(minimumHeight, Math.floor(workHeight * (ratio || 0.8)))
        let width = videoWidth > 0 ? videoWidth : budgetW
        let height = videoHeight > 0 ? videoHeight : budgetH
        if (videoWidth <= 0 || videoHeight <= 0) {
            width = budgetW
            height = Math.round(budgetW * 9 / 16)
        }
        const scale = Math.min(1, budgetW / width, budgetH / height)
        width = Math.max(minimumWidth, Math.round(width * scale))
        height = Math.max(minimumHeight, Math.round(height * scale))
        return Qt.size(width, height)
    }

    /* Full window size: the video area plus whatever chrome the shell draws
       above it. `chromeHeight` is 0 when the title bar overlays the video. */
    function windowSizeFor(videoWidth, videoHeight, workWidth, workHeight, chromeHeight, ratio) {
        const fit = videoFitSize(videoWidth, videoHeight, workWidth, workHeight, ratio)
        return Qt.size(fit.width, fit.height + (chromeHeight || 0))
    }

    /* Size presets from the Video > Window Size menu. */
    function scaledSize(nativeWidth, nativeHeight, factor) {
        const width = Math.round((nativeWidth > 0 ? nativeWidth : 960) * factor)
        const height = Math.round((nativeHeight > 0 ? nativeHeight : 540) * factor)
        return Qt.size(Math.max(minimumWidth, width), Math.max(minimumHeight, height))
    }

    /* Size preset scale 4/3 keeps the exact native pixels; the fit preset
       shrinks to the work-area budget. `chromeHeight` defaults to the shell's
       docked title bar, so presets and open both agree. */
    function aspectFit(nativeWidth, nativeHeight, maxWidth, maxHeight) {
        const w = nativeWidth > 0 ? nativeWidth : 16
        const h = nativeHeight > 0 ? nativeHeight : 9
        const scale = Math.min(1, maxWidth / w, maxHeight / h)
        return Qt.size(Math.max(minimumWidth, Math.round(w * scale)),
                       Math.max(minimumHeight, Math.round(h * scale)))
    }

    /* Picture-in-Picture default is 320 x 180 with the video's own aspect. */
    function pipSize(videoWidth, videoHeight, workWidth, workHeight) {
        const base = 320
        const aspect = (videoWidth > 0 && videoHeight > 0) ? videoWidth / videoHeight : 16 / 9
        let width = base
        let height = Math.round(base / aspect)
        if (height < 100) { height = 100; width = Math.round(100 * aspect) }
        const capW = workWidth > 0 ? Math.round(workWidth * 0.35) : width
        const capH = workHeight > 0 ? Math.round(workHeight * 0.35) : height
        if (width > capW) { width = capW; height = Math.round(width / aspect) }
        if (height > capH) { height = capH; width = Math.round(height * aspect) }
        return Qt.size(Math.max(160, width), Math.max(90, height))
    }

    function aspect(width, height) {
        if (width <= 0 || height <= 0)
            return 16 / 9
        return width / height
    }
}