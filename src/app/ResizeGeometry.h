#pragma once

/* Aspect-locked resize math for the main window (UI-PRD S1: "Aspect ratio
   follows the video while resizing", AC-S1-3 "aspect lock holds at 10 random
   resize drags without drift").

   Kept free of Qt and Win32 so it can be unit tested on any platform. The
   integer values of ResizeEdge match the WMSZ_* constants Windows sends in
   WM_SIZING, so the event filter can pass them straight through. */

namespace lumina {

struct PixelRect
{
    int left = 0;
    int top = 0;
    int right = 0;
    int bottom = 0;

    int width() const { return right - left; }
    int height() const { return bottom - top; }
};

enum ResizeEdge {
    EdgeLeft = 1,
    EdgeRight = 2,
    EdgeTop = 3,
    EdgeTopLeft = 4,
    EdgeTopRight = 5,
    EdgeBottom = 6,
    EdgeBottomLeft = 7,
    EdgeBottomRight = 8,
};

inline constexpr int kMinimumWidth = 320;
inline constexpr int kMinimumHeight = 180;

/* Returns the rectangle Windows should use for the drag in progress.
   `aspect` is the video's display aspect (width / height); `chromeHeight` is
   the part of the window that is not video (a docked title bar). A zero or
   negative aspect, or a zero aspect with chrome only, leaves the rectangle
   untouched. */
inline PixelRect fitResize(int edge, PixelRect rect, double aspect, int chromeHeight,
                           int lastWidth, int lastHeight)
{
    if (!(aspect > 0.0))
        return rect;

    const int chrome = chromeHeight > 0 ? chromeHeight : 0;
    const int startWidth = rect.width() > 0 ? rect.width() : 1;
    const int startHeight = rect.height() > 0 ? rect.height() : 1;

    auto videoHeightFor = [&](int width) {
        return static_cast<int>(width / aspect + 0.5) + chrome;
    };
    auto widthFor = [&](int height) {
        const int videoHeight = height - chrome > 0 ? height - chrome : 1;
        return static_cast<int>(videoHeight * aspect + 0.5);
    };

    int width = startWidth;
    int height = startHeight;

    switch (edge) {
    case EdgeLeft:
    case EdgeRight:
        height = videoHeightFor(width);
        break;
    case EdgeTop:
    case EdgeBottom:
        width = widthFor(height);
        break;
    default: {
        // Corner drag: follow the axis that moved further so the pointer stays
        // near the grabbed corner instead of fighting between both axes.
        const int movedX = lastWidth > 0 ? (width > lastWidth ? width - lastWidth : lastWidth - width) : width;
        const int movedY = lastHeight > 0 ? (height > lastHeight ? height - lastHeight : lastHeight - height) : height;
        if (movedX >= movedY)
            height = videoHeightFor(width);
        else
            width = widthFor(height);
        break;
    }
    }

    if (width < kMinimumWidth) {
        width = kMinimumWidth;
        height = videoHeightFor(width);
    }
    if (height < kMinimumHeight) {
        height = kMinimumHeight;
        width = widthFor(height);
    }
    if (width < kMinimumWidth)
        width = kMinimumWidth;
    if (height < kMinimumHeight)
        height = kMinimumHeight;

    // Keep the edge opposite the drag anchored so the window does not jump.
    PixelRect result = rect;
    const bool fromLeft = edge == EdgeLeft || edge == EdgeTopLeft || edge == EdgeBottomLeft;
    const bool fromTop = edge == EdgeTop || edge == EdgeTopLeft || edge == EdgeTopRight;
    if (fromLeft) {
        result.left = rect.right - width;
        result.right = rect.right;
    } else {
        result.left = rect.left;
        result.right = rect.left + width;
    }
    if (fromTop) {
        result.top = rect.bottom - height;
        result.bottom = rect.bottom;
    } else {
        result.top = rect.top;
        result.bottom = rect.top + height;
    }
    return result;
}

} // namespace lumina