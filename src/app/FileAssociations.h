#pragma once

#include <QObject>
#include <QStringList>
#include <QUrl>

class QTextStream;

/* Windows file-association model shared by the app, the installer and
   scripts/register-defaults.ps1.

   The playable-extension list lives in src/resources/file-associations.txt and
   is compiled into the executable, so there is exactly one list to maintain.
   Each format group maps to a per-format ProgID (Lumina.Video.MP4,
   Lumina.Audio.FLAC, Lumina.Playlist, ...) carrying its own embedded Win32
   document icon resource, while Lumina.Media is preserved for compatibility. */
class FileAssociations : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;

    // Every extension Lumina opens, lower case with a leading dot.
    static QStringList extensions();
    // Filtered by category names: "video", "audio", "playlist" (empty = all).
    static QStringList extensionsForCategories(const QStringList &categories);
    static QString progId();
    static QString progIdForExtension(const QString &ext);
    static int iconResourceIdForExtension(const QString &ext);
    static QString friendlyTypeNameForExtension(const QString &ext);
    static bool isLuminaProgId(const QString &progId);
    static QString stripHkcuPrefix(const QString &key);
    static QString appId();
    static QString friendlyName();
    static QString defaultIconPath();

    // ms-settings:defaultapps?registeredAppUser=Lumina
    static QUrl settingsUrl();

    static bool registered();
    static int pendingCount();
    static QStringList pendingTypes();
    static bool registerDefaults(QString *error = nullptr,
                                 const QStringList &categories = {});
    static bool unregisterDefaults(QString *error = nullptr);
    static bool registerContextMenu(QString *error = nullptr);
    static bool unregisterContextMenu(QString *error = nullptr);
    static bool openDefaultAppsSettings();
    static QStringList registeredTypes();

    // QML surface.
    Q_INVOKABLE QStringList extensionsList() const { return registeredTypes(); }
    Q_INVOKABLE bool isRegistered() const { return registered(); }
    Q_INVOKABLE int pendingExtensionCount() const { return pendingCount(); }
    Q_INVOKABLE QStringList pendingExtensions() const { return pendingTypes(); }
    Q_INVOKABLE bool registerDefaultsNow() const { return registerDefaults(); }
    Q_INVOKABLE bool unregisterDefaultsNow() const { return unregisterDefaults(); }
    Q_INVOKABLE bool openDefaultAppsPage() const {
        return (registered() || registerTypes(registeredTypes(), nullptr)) && openDefaultAppsSettings();
    }
    Q_INVOKABLE QString appName() const { return friendlyName(); }
    Q_INVOKABLE int extensionCount() const { return extensions().size(); }
private:
    static bool registerTypes(const QStringList &types, QString *error);
};
