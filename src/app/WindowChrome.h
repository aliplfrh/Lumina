#pragma once

#include <QObject>
#include <QPointer>
#include <QQuickWindow>

class WindowChrome : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;
    void attach(QQuickWindow *window);
    Q_INVOKABLE void setAlwaysOnTop(bool enabled);

private:
    void apply();
    QPointer<QQuickWindow> m_window;
    bool m_alwaysOnTop = false;
};
