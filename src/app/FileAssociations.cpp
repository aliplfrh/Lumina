#include "FileAssociations.h"

#include "AppInfo.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QSettings>
#include <QStringList>

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <shlobj.h>
#include <shlguid.h>
#include <shobjidl.h>
#endif

namespace {

constexpr const char *kProgId = "Lumina.Media";
constexpr const char *kAppId = "Lumina";

QStringList parseList(const QByteArray &text)
{
    QStringList extensions;
    static const QRegularExpression whitespace(QStringLiteral("\\s+"));
    for (const auto &rawLine : QString::fromUtf8(text).split('\n')) {
        const auto line = rawLine.trimmed();
        if (line.isEmpty() || line.startsWith('#'))
            continue;
        for (const auto &token : line.split(whitespace, Qt::SkipEmptyParts)) {
            auto ext = token.trimmed().toLower();
            if (ext.isEmpty())
                continue;
            if (!ext.startsWith('.'))
                ext.prepend('.');
            if (!extensions.contains(ext))
                extensions.append(ext);
        }
    }
    extensions.sort();
    return extensions;
}

#ifdef Q_OS_WIN
QString classesKey(const QString &suffix)
{
    return QStringLiteral("HKEY_CURRENT_USER\\Software\\Classes\\") + suffix;
}

QString capabilitiesKey(const QString &suffix = {})
{
    auto key = QStringLiteral("HKEY_CURRENT_USER\\Software\\") + kAppId
        + QStringLiteral("\\Capabilities");
    if (!suffix.isEmpty())
        key += QLatin1Char('\\') + suffix;
    return key;
}

QString appPathsKey()
{
    return QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion"
                          "\\App Paths\\Lumina.exe");
}

QString userChoiceKey(const QString &ext)
{
    return QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion"
                          "\\Explorer\\FileExts\\%1\\UserChoice").arg(ext);
}

QString fileExtsKey(const QString &suffix)
{
    return QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion"
                          "\\Explorer\\FileExts\\%1").arg(suffix);
}

QString executablePath()
{
    return QCoreApplication::applicationFilePath();
}

QString iconReference()
{
    return QDir::toNativeSeparators(executablePath()) + QStringLiteral(",0");
}

QString openCommand()
{
    // %1 is the file; quoting both keeps paths with spaces working from
    // Explorer's double-click and from the Open-with list.
    return QStringLiteral("\"%1\" \"%2\"")
        .arg(QDir::toNativeSeparators(executablePath()), QStringLiteral("%1"));
}

void writeString(const QString &key, const QString &name, const QString &value)
{
    QSettings settings(key, QSettings::NativeFormat);
    settings.setValue(name, value);
    settings.sync();
}

void clearKey(const QString &key)
{
    QSettings settings(key, QSettings::NativeFormat);
    settings.remove(QString());
    settings.sync();
}

/* OpenWithProgids entries are REG_NONE with no data. Writing an empty REG_SZ
   instead makes the shell treat the ProgId as malformed and silently skip it,
   so this one value type goes through the Win32 API directly (QSettings cannot
   express REG_NONE). `key` is a full HKEY_CURRENT_USER\... path. */
void writeNone(const QString &key, const QString &name)
{
    static const QString prefix = QStringLiteral("HKEY_CURRENT_USER\\");
    if (!key.startsWith(prefix, Qt::CaseInsensitive))
        return;
    const auto subKey = key.mid(prefix.size()).toStdWString();
    HKEY handle = nullptr;
    if (RegCreateKeyExW(HKEY_CURRENT_USER, subKey.c_str(), 0, nullptr, 0,
                        KEY_SET_VALUE, nullptr, &handle, nullptr) != ERROR_SUCCESS) {
        return;
    }
    const auto valueName = name.toStdWString();
    RegSetValueExW(handle, valueName.c_str(), 0, REG_NONE, nullptr, 0);
    RegCloseKey(handle);
}

/* Rewrites `key` so it holds exactly `names`. Individual values are removed by
   name rather than deleting the key: deleting a key that this process still
   has open leaves it in a "marked for deletion" state, after which every write
   to the same path silently fails until the handle closes. */
void writeValueSet(const QString &key, const QStringList &names, const QString &value)
{
    QSettings settings(key, QSettings::NativeFormat);
    const auto existing = settings.childKeys();
    for (const auto &name : existing) {
        if (!names.contains(name))
            settings.remove(name);
    }
    for (const auto &name : names)
        settings.setValue(name, value);
    settings.sync();
}

QString readString(const QString &key, const QString &name)
{
    const QSettings settings(key, QSettings::NativeFormat);
    return settings.value(name).toString();
}

/* True when the key exists but carries no ProgId value — the state Windows
   leaves behind after an app is uninstalled. QSettings cannot distinguish
   "key absent" from "value empty", so this asks the registry directly. */
bool userChoiceIsEmpty(const QString &ext)
{
    HKEY handle = nullptr;
    const auto path = userChoiceKey(ext).toStdWString();
    if (RegOpenKeyExW(HKEY_CURRENT_USER, path.c_str(), 0, KEY_READ, &handle) != ERROR_SUCCESS)
        return false;
    wchar_t buffer[512];
    DWORD size = sizeof(buffer);
    DWORD type = 0;
    const auto status = RegQueryValueExW(handle, L"ProgId", nullptr, &type,
                                         reinterpret_cast<LPBYTE>(buffer), &size);
    RegCloseKey(handle);
    if (status != ERROR_SUCCESS)
        return true; // key present, no ProgId value
    const QString progId = QString::fromWCharArray(buffer, static_cast<int>(size / sizeof(wchar_t)))
                               .remove(QChar('\0'));
    return progId.isEmpty();
}

/* Deleting a key only succeeds when Windows has not protected it. UserChoice
   keys carry a deny-write ACE once the shell has blessed them, so this returns
   whether the key is really gone.

   RegDeleteTreeW removes the values and subkeys but deliberately leaves the
   (now empty) key, so a second call to RegDeleteKeyW is required to finish the
   job. */
bool deleteKeyTree(const QString &key)
{
    const auto path = key.toStdWString();
    RegDeleteTreeW(HKEY_CURRENT_USER, path.c_str());
    RegDeleteKeyW(HKEY_CURRENT_USER, path.c_str());
    HKEY handle = nullptr;
    const bool gone = RegOpenKeyExW(HKEY_CURRENT_USER, path.c_str(), 0, KEY_READ, &handle)
        != ERROR_SUCCESS;
    if (handle)
        RegCloseKey(handle);
    return gone;
}

/* True when `progId` resolves to an actual open command, i.e. the app it names
   is still installed. Used to detect choices that can never work. */
bool progIdRegistered(const QString &progId)
{
    const QSettings command(classesKey(progId + QStringLiteral("\\shell\\open\\command")),
                            QSettings::NativeFormat);
    return command.contains(QStringLiteral("."));
}
#endif

} // namespace

QStringList FileAssociations::extensions()
{
    static const QStringList cached = [] {
        QFile file(QStringLiteral(":/associations/file-associations.txt"));
        if (!file.open(QIODevice::ReadOnly)) {
            // A build without the resource must not silently claim nothing.
            qWarning("Lumina: qrc:/associations/file-associations.txt is missing");
            return QStringList{};
        }
        return parseList(file.readAll());
    }();
    return cached;
}

QString FileAssociations::progId() { return QString::fromLatin1(kProgId); }
QString FileAssociations::appId() { return QString::fromLatin1(kAppId); }
QString FileAssociations::friendlyName() { return QStringLiteral("Lumina media player"); }
QString FileAssociations::defaultIconPath() { return QStringLiteral(":/branding/lumina.png"); }

QUrl FileAssociations::settingsUrl()
{
    return QUrl(QStringLiteral("ms-settings:defaultapps"));
}

bool FileAssociations::registered()
{
#ifdef Q_OS_WIN
    const QSettings progId(classesKey(QString::fromLatin1(kProgId)), QSettings::NativeFormat);
    if (progId.allKeys().isEmpty())
        return false;
    const QSettings capabilities(capabilitiesKey(), QSettings::NativeFormat);
    return !capabilities.allKeys().isEmpty();
#else
    return false;
#endif
}

int FileAssociations::pendingCount()
{
#ifdef Q_OS_WIN
    int count = 0;
    for (const auto &ext : extensions()) {
        const QString current = readString(userChoiceKey(ext), QStringLiteral("ProgId"));
        if (!current.isEmpty() && current != QString::fromLatin1(kProgId))
            ++count;
    }
    return count;
#else
    return 0;
#endif
}

QStringList FileAssociations::pendingTypes()
{
    QStringList pending;
#ifdef Q_OS_WIN
    for (const auto &ext : extensions()) {
        const QString current = readString(userChoiceKey(ext), QStringLiteral("ProgId"));
        if (!current.isEmpty() && current != QString::fromLatin1(kProgId))
            pending.append(ext);
    }
#endif
    return pending;
}

int FileAssociations::repairDanglingChoices()
{
#ifdef Q_OS_WIN
    // A UserChoice key with no ProgId, or one naming a ProgId that no longer
    // exists, makes Windows show "How do you want to open this file?" forever.
    // Removing it is safe: Windows then falls back to HKCU\Software\Classes.
    int repaired = 0;
    for (const auto &ext : extensions()) {
        if (userChoiceIsEmpty(ext)) {
            if (deleteKeyTree(userChoiceKey(ext)))
                ++repaired;
            continue;
        }
        const QSettings choice(userChoiceKey(ext), QSettings::NativeFormat);
        const QString progId = choice.value(QStringLiteral("ProgId")).toString();
        if (!progId.isEmpty() && !progIdRegistered(progId)) {
            if (deleteKeyTree(userChoiceKey(ext)))
                ++repaired;
        }
    }
    if (repaired > 0)
        SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return repaired;
#else
    return 0;
#endif
}

bool FileAssociations::registerDefaults(QString *error)
{
#ifdef Q_OS_WIN
    const auto exe = executablePath();
    if (!QFileInfo::exists(exe)) {
        if (error)
            *error = QStringLiteral("Executable not found: %1").arg(exe);
        return false;
    }
    const auto types = extensions();
    if (types.isEmpty()) {
        if (error)
            *error = QStringLiteral("No file types were compiled into the executable.");
        return false;
    }

    const auto progIdName = QString::fromLatin1(kProgId);

    // 1. The ProgID: command line, icon and friendly name for the type.
    writeString(classesKey(progIdName), QStringLiteral("."), friendlyName());
    writeString(classesKey(progIdName), QStringLiteral("FriendlyTypeName"), friendlyName());
    writeString(classesKey(progIdName), QStringLiteral("AppUserModelID"),
                AppInfo::appUserModelId());
    writeString(classesKey(progIdName + QStringLiteral("\\DefaultIcon")),
                QStringLiteral("."), iconReference());
    writeString(classesKey(progIdName + QStringLiteral("\\shell\\open\\command")),
                QStringLiteral("."), openCommand());

    // 2. Applications\Lumina.exe with SupportedTypes: this is what the Open
    //    with dialog and the Default apps list enumerate.
    const QString application = QStringLiteral("Applications\\Lumina.exe");
    writeString(classesKey(application), QStringLiteral("."), AppInfo::displayName());
    writeString(classesKey(application + QStringLiteral("\\DefaultIcon")),
                QStringLiteral("."), iconReference());
    writeString(classesKey(application + QStringLiteral("\\shell\\open\\command")),
                QStringLiteral("."), openCommand());
    writeValueSet(classesKey(application + QStringLiteral("\\SupportedTypes")), types, QString());

    // 3. RegisteredApplications + Capabilities: the documented pair that puts
    //    the app on Settings > Apps > Default apps.
    writeString(QStringLiteral("HKEY_CURRENT_USER\\Software\\RegisteredApplications"),
                QString::fromLatin1(kAppId),
                QStringLiteral("Software\\%1\\Capabilities").arg(QString::fromLatin1(kAppId)));
    writeString(capabilitiesKey(), QStringLiteral("ApplicationName"), AppInfo::displayName());
    writeString(capabilitiesKey(), QStringLiteral("ApplicationDescription"), friendlyName());
    writeString(capabilitiesKey(), QStringLiteral("ApplicationIcon"), iconReference());
    writeValueSet(capabilitiesKey(QStringLiteral("FileAssociations")), types, progIdName);

    // 4. Claim each extension where Windows still allows it. An existing
    //    per-user choice (UserChoice) is protected by the OS; it is left alone
    //    and reported by pendingTypes().
    for (const auto &ext : types) {
        writeString(classesKey(ext), QStringLiteral("."), progIdName);
        writeNone(classesKey(ext + QStringLiteral("\\OpenWithProgids")), progIdName);
        // Explorer also keeps a per-extension candidate list in FileExts; the
        // shell reads it before consulting Classes, so writing both makes the
        // new handler appear in "Open with" immediately rather than after a
        // sign-out.
        writeNone(fileExtsKey(ext + QStringLiteral("\\OpenWithProgids")), progIdName);
    }

    // 5. App Paths makes `start lumina` and the Run dialog find the app.
    writeString(appPathsKey(), QStringLiteral("."), QDir::toNativeSeparators(exe));
    writeString(appPathsKey(), QStringLiteral("Path"),
                QDir::toNativeSeparators(QFileInfo(exe).path()));

    // 6. Clear choices that point at an app which is no longer installed.
    //    This runs last: the shell holds UserChoice keys open while the
    //    association writes above are in flight, and a key with a live handle
    //    cannot be deleted.
    repairDanglingChoices();

    // Tell the shell to re-read associations so the new ProgID appears
    // immediately instead of after the next sign-in.
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return true;
#else
    if (error)
        *error = QStringLiteral("File associations are only implemented on Windows.");
    return false;
#endif
}

bool FileAssociations::unregisterDefaults(QString *error)
{
#ifdef Q_OS_WIN
    const auto progIdName = QString::fromLatin1(kProgId);
    for (const auto &ext : extensions()) {
        const QString key = classesKey(ext);
        if (readString(key, QStringLiteral(".")) == progIdName)
            clearKey(key);
        QSettings openWith(key + QStringLiteral("\\OpenWithProgids"),
                           QSettings::NativeFormat);
        openWith.remove(progIdName);
        openWith.sync();
    }
    clearKey(classesKey(QStringLiteral("Applications\\Lumina.exe")));
    clearKey(classesKey(progIdName));
    clearKey(capabilitiesKey());

    QSettings registered(QStringLiteral("HKEY_CURRENT_USER\\Software\\RegisteredApplications"),
                         QSettings::NativeFormat);
    registered.remove(QString::fromLatin1(kAppId));
    registered.sync();

    clearKey(appPathsKey());
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return true;
#else
    Q_UNUSED(error);
    if (error)
        *error = QStringLiteral("File associations are only implemented on Windows.");
    return false;
#endif
}

void FileAssociations::openDefaultAppsSettings()
{
#ifdef Q_OS_WIN
    // The documented entry point for "let the user finish this": opens
    // Settings > Apps > Default apps filtered to this app when the shell
    // supports it.
    HRESULT hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    const bool ownsCom = SUCCEEDED(hr);
    if (ownsCom || hr == RPC_E_CHANGED_MODE) {
        IApplicationAssociationRegistrationUI *ui = nullptr;
        hr = CoCreateInstance(CLSID_ApplicationAssociationRegistrationUI, nullptr,
                              CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&ui));
        if (SUCCEEDED(hr) && ui) {
            const auto name = AppInfo::displayName().toStdWString();
            const HRESULT launchResult = ui->LaunchAdvancedAssociationUI(name.c_str());
            ui->Release();
            if (ownsCom)
                CoUninitialize();
            if (SUCCEEDED(launchResult))
                return;
        }
        if (ownsCom)
            CoUninitialize();
    }
    ShellExecuteW(nullptr, L"open", L"ms-settings:defaultapps", nullptr, nullptr,
                  SW_SHOWNORMAL);
#endif
}
