#include "WindowChrome.h"
#include "ResizeGeometry.h"

#include <QGuiApplication>
#include <QScreen>

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <dwmapi.h>
#endif

#include <algorithm>

WindowChrome::WindowChrome(QObject *parent) : QObject(parent)
{
    qApp->installNativeEventFilter(this);
}

WindowChrome::~WindowChrome()
{
    if (qApp)
        qApp->removeNativeEventFilter(this);
}

void WindowChrome::attach(QQuickWindow *window)
{
    m_window = window;
    if (window)
        connect(window, &QWindow::visibilityChanged, this, [this] { apply(); });
    apply();
}

void WindowChrome::setAlwaysOnTop(bool enabled)
{
    m_alwaysOnTop = enabled;
    apply();
}

void WindowChrome::setAspectLock(bool locked, int videoWidth, int videoHeight, int chromeHeight)
{
    m_aspectLocked = locked;
    m_aspect = (videoWidth > 0 && videoHeight > 0)
        ? static_cast<double>(videoWidth) / static_cast<double>(videoHeight)
        : 0.0;
    m_chromeHeight = std::max(0, chromeHeight);
}

QRectF WindowChrome::workArea(QQuickWindow *window) const
{
    QScreen *screen = window ? window->screen() : nullptr;
    if (!screen)
        screen = QGuiApplication::primaryScreen();
    if (!screen)
        return {};
    return screen->availableGeometry();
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

bool WindowChrome::nativeEventFilter(const QByteArray &eventType, void *message, qintptr *result)
{
    Q_UNUSED(result);
    if (!m_window || !m_aspectLocked || m_aspect <= 0.0 || eventType != "windows_generic_MSG")
        return false;
#ifdef Q_OS_WIN
    auto *msg = static_cast<MSG *>(message);
    // The native event filter also receives resize events from Music Mode,
    // Settings and dialogs. Only the actual video window has an aspect lock.
    if (!msg || msg->message != WM_SIZING
        || msg->hwnd != reinterpret_cast<HWND>(m_window->winId()))
        return false;
    if (m_window->visibility() == QWindow::FullScreen
        || m_window->visibility() == QWindow::Maximized)
        return false;
    auto *rect = reinterpret_cast<RECT *>(msg->lParam);
    if (!rect)
        return false;

    lumina::PixelRect current{rect->left, rect->top, rect->right, rect->bottom};
    const auto fitted = lumina::fitResize(static_cast<int>(msg->wParam), current,
                                          m_aspect, qRound(m_chromeHeight * m_window->devicePixelRatio()),
                                          m_lastWidth, m_lastHeight);
    m_lastWidth = current.width();
    m_lastHeight = current.height();
    rect->left = fitted.left;
    rect->top = fitted.top;
    rect->right = fitted.right;
    rect->bottom = fitted.bottom;
    return true;
#else
    Q_UNUSED(message);
    return false;
#endif
}
