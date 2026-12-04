#pragma once

#include <QObject>
#include <QStringList>
#include <QUrl>

class QTextStream;

/* Windows file-association model shared by the app, the installer and
   scripts/register-defaults.ps1.

   The playable-extension list lives in src/resources/file-associations.txt and
   is compiled into the executable, so there is exactly one list to maintain.
   Windows keys the association off the ProgID "Lumina.Media"; the
   AppUserModelID in AppInfo ties the taskbar entry to it.

   The instance methods are Q_INVOKABLE so the Settings > Default apps pane can
   show live state and trigger a re-register without a separate helper. */
class FileAssociations : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;

    // Every extension Lumina opens, lower case with a leading dot.
    static QStringList extensions();
    static QString progId();
    static QString appId();
    static QString friendlyName();
    static QString defaultIconPath();

    // ms-settings:defaultapps
    static QUrl settingsUrl();

    static bool registered();
    static int pendingCount();
    static QStringList pendingTypes();
    static bool registerDefaults(QString *error = nullptr);
    static bool unregisterDefaults(QString *error = nullptr);
    // Removes per-user choices that name an app which no longer exists; those
    // make Windows show the "open with" prompt on every double-click.
    static int repairDanglingChoices();
    static void openDefaultAppsSettings();

    // QML surface.
    Q_INVOKABLE QStringList extensionsList() const { return extensions(); }
    Q_INVOKABLE bool isRegistered() const { return registered(); }
    Q_INVOKABLE int pendingExtensionCount() const { return pendingCount(); }
    Q_INVOKABLE QStringList pendingExtensions() const { return pendingTypes(); }
    Q_INVOKABLE bool registerDefaultsNow() const { return registerDefaults(); }
    Q_INVOKABLE bool unregisterDefaultsNow() const { return unregisterDefaults(); }
    Q_INVOKABLE void openDefaultAppsPage() const { openDefaultAppsSettings(); }
    Q_INVOKABLE QString appName() const { return friendlyName(); }
    Q_INVOKABLE int extensionCount() const { return extensions().size(); }
};