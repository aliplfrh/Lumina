#include "WindowChrome.h"

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <dwmapi.h>
#endif

void WindowChrome::attach(QQuickWindow *window)
{
    m_window = window;
    connect(window, &QWindow::visibilityChanged, this, [this] { apply(); });
    apply();
}

void WindowChrome::setAlwaysOnTop(bool enabled)
{
    m_alwaysOnTop = enabled;
    apply();
}

void WindowChrome::apply()
{
    if (!m_window)
        return;
#ifdef Q_OS_WIN
    const auto handle = reinterpret_cast<HWND>(m_window->winId());
    const BOOL dark = TRUE;
    const auto corners = m_window->visibility() == QWindow::FullScreen
        ? DWMWCP_DONOTROUND : DWMWCP_ROUND;
    // On Windows 10 unsupported corner attributes are harmlessly ignored.
    DwmSetWindowAttribute(handle, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark, sizeof(dark));
    DwmSetWindowAttribute(handle, DWMWA_WINDOW_CORNER_PREFERENCE, &corners, sizeof(corners));
    SetWindowPos(handle, m_alwaysOnTop ? HWND_TOPMOST : HWND_NOTOPMOST,
                 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
#endif
}
