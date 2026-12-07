#pragma once

#include <QObject>
#include <QString>

/* App identity used by the window, the taskbar and the file associations.
   Windows keys the taskbar group and the "Set default" list off the
   AppUserModelID, so it must match what the installer registers. */
class AppInfo : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString appUserModelId READ appUserModelId CONSTANT)
    Q_PROPERTY(QString displayName READ displayName CONSTANT)
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QString uiFontFamily READ uiFontFamily CONSTANT)
public:
    using QObject::QObject;

    static QString appUserModelId();
    static QString displayName();
    QString version() const;
    static QString uiFontFamily();

    /* Loads bundled Inter weights and sets the application default UI font
       (prefers locally installed SF Pro Text / Display, otherwise bundled Inter). */
    static QString initUiFont();

    /* Tells Windows to group this window under Lumina rather than under the
       executable path. Must be called after the window exists; the handle is
       passed as a quintptr so nothing here needs Qt's private window API. */
    Q_INVOKABLE static void setWindowAppId(quintptr windowHandle);
};