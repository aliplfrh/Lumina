#pragma once

#include <QAbstractNativeEventFilter>
#include <QObject>
#include <QPointer>
#include <QRectF>
#include <QQuickWindow>

class WindowChrome : public QObject, public QAbstractNativeEventFilter
{
    Q_OBJECT
public:
    explicit WindowChrome(QObject *parent = nullptr);
    ~WindowChrome() override;

    void attach(QQuickWindow *window);
    Q_INVOKABLE void setAlwaysOnTop(bool enabled);
    // Screen work area (excludes the taskbar) for the screen this window is on.
    Q_INVOKABLE QRectF workArea(QQuickWindow *window) const;
    // Locks the window to the video aspect while the user drags an edge.
    // videoWidth/videoHeight are mpv's display size; chromeHeight is the part
    // of the window reserved for docked controls and title bar. Zero size unlocks.
    Q_INVOKABLE void setAspectLock(bool locked, int videoWidth, int videoHeight,
                                   int chromeHeight);

    bool nativeEventFilter(const QByteArray &eventType, void *message,
                           qintptr *result) override;

private:
    void apply();
    QPointer<QQuickWindow> m_window;
    bool m_alwaysOnTop = false;
    bool m_aspectLocked = true;
    double m_aspect = 0.0;
    int m_chromeHeight = 0;
    int m_lastWidth = 0;
    int m_lastHeight = 0;
};
