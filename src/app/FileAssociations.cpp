#include "FileAssociations.h"

#include "AppInfo.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QRegularExpression>
#include <QSet>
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
#include <shellapi.h>
#endif

namespace {

constexpr const char *kProgId = "Lumina.Media";
constexpr const char *kAppId = "Lumina";

struct FormatGroup {
    const char *progId;
    const char *friendlyName;
    int iconResourceId;
};

struct CategorizedExtensions {
    QStringList all;
    QStringList video;
    QStringList audio;
    QStringList playlist;
};

FormatGroup groupForExtension(const QString &rawExt)
{
    QString ext = rawExt.trimmed().toLower();
    if (!ext.startsWith(QLatin1Char('.')))
        ext.prepend(QLatin1Char('.'));

    if (ext == ".mp4") return {"Lumina.Video.MP4", "Lumina MP4 Video", 101};
    if (ext == ".mkv") return {"Lumina.Video.MKV", "Lumina MKV Video", 102};
    if (ext == ".webm") return {"Lumina.Video.WebM", "Lumina WebM Video", 103};
    if (ext == ".avi") return {"Lumina.Video.AVI", "Lumina AVI Video", 104};
    if (ext == ".mov") return {"Lumina.Video.MOV", "Lumina QuickTime Video", 105};
    if (ext == ".ts" || ext == ".m2ts" || ext == ".mts")
        return {"Lumina.Video.TS", "Lumina Transport Stream Video", 106};
    if (ext == ".flv" || ext == ".f4v")
        return {"Lumina.Video.FLV", "Lumina Flash Video", 107};
    if (ext == ".wmv") return {"Lumina.Video.WMV", "Lumina WMV Video", 108};
    if (ext == ".asf") return {"Lumina.Video.ASF", "Lumina ASF Video", 109};
    if (ext == ".rm" || ext == ".rmvb" || ext == ".ra")
        return {"Lumina.Video.RM", "Lumina RealMedia File", 110};
    if (ext == ".3gp" || ext == ".3g2")
        return {"Lumina.Video.3GP", "Lumina 3GP Video", 111};

    if (ext == ".mp3") return {"Lumina.Audio.MP3", "Lumina MP3 Audio", 113};
    if (ext == ".m4a" || ext == ".m4b")
        return {"Lumina.Audio.M4A", "Lumina M4A Audio", 114};
    if (ext == ".aac") return {"Lumina.Audio.AAC", "Lumina AAC Audio", 115};
    if (ext == ".flac") return {"Lumina.Audio.FLAC", "Lumina FLAC Audio", 116};
    if (ext == ".wav" || ext == ".wave")
        return {"Lumina.Audio.WAV", "Lumina WAV Audio", 117};
    if (ext == ".ogg" || ext == ".oga" || ext == ".opus")
        return {"Lumina.Audio.OGG", "Lumina Ogg Audio", 118};

    if (ext == ".m3u" || ext == ".m3u8" || ext == ".pls" || ext == ".xspf")
        return {"Lumina.Playlist", "Lumina Media Playlist", 120};

    static const QSet<QString> kOtherAudio = {
        ".ac3", ".eac3", ".dts", ".wma", ".aiff", ".aif", ".ape", ".mka",
        ".amr", ".awb", ".wv", ".tta", ".tak", ".spx", ".au", ".snd"
    };
    if (kOtherAudio.contains(ext))
        return {"Lumina.Audio.Other", "Lumina Audio File", 119};

    return {"Lumina.Video.Other", "Lumina Video File", 112};
}

QStringList allKnownProgIds()
{
    return {
        QStringLiteral("Lumina.Media"),
        QStringLiteral("Lumina.Video.MP4"),
        QStringLiteral("Lumina.Video.MKV"),
        QStringLiteral("Lumina.Video.WebM"),
        QStringLiteral("Lumina.Video.AVI"),
        QStringLiteral("Lumina.Video.MOV"),
        QStringLiteral("Lumina.Video.TS"),
        QStringLiteral("Lumina.Video.FLV"),
        QStringLiteral("Lumina.Video.WMV"),
        QStringLiteral("Lumina.Video.ASF"),
        QStringLiteral("Lumina.Video.RM"),
        QStringLiteral("Lumina.Video.3GP"),
        QStringLiteral("Lumina.Video.Other"),
        QStringLiteral("Lumina.Audio.MP3"),
        QStringLiteral("Lumina.Audio.M4A"),
        QStringLiteral("Lumina.Audio.AAC"),
        QStringLiteral("Lumina.Audio.FLAC"),
        QStringLiteral("Lumina.Audio.WAV"),
        QStringLiteral("Lumina.Audio.OGG"),
        QStringLiteral("Lumina.Audio.Other"),
        QStringLiteral("Lumina.Playlist"),
    };
}

CategorizedExtensions parseCategorized(const QByteArray &text)
{
    CategorizedExtensions result;
    static const QRegularExpression whitespace(QStringLiteral("\\s+"));
    QString currentCategory;

    for (const auto &rawLine : QString::fromUtf8(text).split('\n')) {
        const auto line = rawLine.trimmed();
        if (line.isEmpty())
            continue;
        if (line.startsWith('#')) {
            const QString heading = line.mid(1).trimmed().toLower();
            if (heading.startsWith(QStringLiteral("video")))
                currentCategory = QStringLiteral("video");
            else if (heading.startsWith(QStringLiteral("audio")))
                currentCategory = QStringLiteral("audio");
            else if (heading.startsWith(QStringLiteral("playlist")))
                currentCategory = QStringLiteral("playlist");
            continue;
        }
        for (const auto &token : line.split(whitespace, Qt::SkipEmptyParts)) {
            auto ext = token.trimmed().toLower();
            if (ext.isEmpty())
                continue;
            if (!ext.startsWith('.'))
                ext.prepend('.');
            if (!result.all.contains(ext))
                result.all.append(ext);
            if (currentCategory == QStringLiteral("video") && !result.video.contains(ext))
                result.video.append(ext);
            else if (currentCategory == QStringLiteral("audio") && !result.audio.contains(ext))
                result.audio.append(ext);
            else if (currentCategory == QStringLiteral("playlist") && !result.playlist.contains(ext))
                result.playlist.append(ext);
        }
    }
    result.all.sort();
    result.video.sort();
    result.audio.sort();
    result.playlist.sort();
    return result;
}

const CategorizedExtensions &cachedExtensions()
{
    static const CategorizedExtensions cached = [] {
        QFile file(QStringLiteral(":/associations/file-associations.txt"));
        if (!file.open(QIODevice::ReadOnly)) {
            qWarning("Lumina: qrc:/associations/file-associations.txt is missing");
            return CategorizedExtensions{};
        }
        return parseCategorized(file.readAll());
    }();
    return cached;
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

QStringList contextMenuKeys()
{
    return {
        classesKey(QStringLiteral("SystemFileAssociations\\video\\shell\\PlayWithLumina")),
        classesKey(QStringLiteral("SystemFileAssociations\\audio\\shell\\PlayWithLumina")),
        classesKey(QStringLiteral("Directory\\shell\\PlayWithLumina")),
    };
}

QString executablePath()
{
    return QCoreApplication::applicationFilePath();
}

QString appIconReference()
{
    return QDir::toNativeSeparators(executablePath()) + QStringLiteral(",0");
}

QString resourceIconReference(int resourceId)
{
    // Negative numbers select an exact Win32 RT_GROUP_ICON resource ID from
    // Lumina.exe (lumina.rc defines IDs 101-120 for per-format document icons).
    if (resourceId <= 1)
        return appIconReference();
    return QDir::toNativeSeparators(executablePath()) + QStringLiteral(",-%1").arg(resourceId);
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
    const QString sub = FileAssociations::stripHkcuPrefix(key);
    if (sub.isEmpty())
        return;
    const auto subKey = sub.toStdWString();
    HKEY handle = nullptr;
    if (RegCreateKeyExW(HKEY_CURRENT_USER, subKey.c_str(), 0, nullptr, 0,
                        KEY_SET_VALUE, nullptr, &handle, nullptr) != ERROR_SUCCESS) {
        return;
    }
    const auto valueName = name.toStdWString();
    RegSetValueExW(handle, valueName.c_str(), 0, REG_NONE, nullptr, 0);
    RegCloseKey(handle);
}

/* Rewrites `key` so it holds exactly `names` -> `value`. Individual values are
   removed by name rather than deleting the key: deleting a key that this
   process still has open leaves it in a "marked for deletion" state. */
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

void writeValueMap(const QString &key, const QHash<QString, QString> &entries)
{
    QSettings settings(key, QSettings::NativeFormat);
    const auto existing = settings.childKeys();
    for (const auto &name : existing) {
        if (!entries.contains(name))
            settings.remove(name);
    }
    for (auto it = entries.cbegin(); it != entries.cend(); ++it)
        settings.setValue(it.key(), it.value());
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
    const auto subPath = FileAssociations::stripHkcuPrefix(userChoiceKey(ext)).toStdWString();
    if (subPath.empty())
        return false;
    if (RegOpenKeyExW(HKEY_CURRENT_USER, subPath.c_str(), 0, KEY_READ, &handle) != ERROR_SUCCESS)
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
    const auto subPath = FileAssociations::stripHkcuPrefix(key).toStdWString();
    if (subPath.empty())
        return false;
    RegDeleteTreeW(HKEY_CURRENT_USER, subPath.c_str());
    RegDeleteKeyW(HKEY_CURRENT_USER, subPath.c_str());
    HKEY handle = nullptr;
    const bool gone = RegOpenKeyExW(HKEY_CURRENT_USER, subPath.c_str(), 0, KEY_READ, &handle)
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
    if (command.contains(QStringLiteral(".")))
        return true;
    // Also check HKCR/HKLM so system-wide apps (e.g. VLC, WMP) are not falsely
    // treated as uninstalled when they only live in HKEY_CLASSES_ROOT.
    const QSettings systemCmd(
        QStringLiteral("HKEY_CLASSES_ROOT\\%1\\shell\\open\\command").arg(progId),
        QSettings::NativeFormat);
    return systemCmd.contains(QStringLiteral("."));
}

bool isWindows11OrLater()
{
    const QSettings ver(
        QStringLiteral("HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion"),
        QSettings::NativeFormat);
    bool ok = false;
    const int build = ver.value(QStringLiteral("CurrentBuildNumber")).toString().toInt(&ok);
    return ok && build >= 22000;
}

void writeProgId(const QString &progIdName, const QString &friendlyType, int iconResourceId)
{
    writeString(classesKey(progIdName), QStringLiteral("."), friendlyType);
    writeString(classesKey(progIdName), QStringLiteral("FriendlyTypeName"), friendlyType);
    writeString(classesKey(progIdName), QStringLiteral("AppUserModelID"),
                AppInfo::appUserModelId());
    writeString(classesKey(progIdName + QStringLiteral("\\DefaultIcon")),
                QStringLiteral("."), resourceIconReference(iconResourceId));
    writeString(classesKey(progIdName + QStringLiteral("\\shell\\open\\command")),
                QStringLiteral("."), openCommand());
}
#endif

} // namespace

QStringList FileAssociations::extensions()
{
    return cachedExtensions().all;
}

QStringList FileAssociations::extensionsForCategories(const QStringList &categories)
{
    if (categories.isEmpty())
        return cachedExtensions().all;

    QStringList selected;
    for (const QString &raw : categories) {
        const QString cat = raw.trimmed().toLower();
        if (cat == QStringLiteral("all"))
            return cachedExtensions().all;
        const QStringList *bucket = nullptr;
        if (cat == QStringLiteral("video"))
            bucket = &cachedExtensions().video;
        else if (cat == QStringLiteral("audio"))
            bucket = &cachedExtensions().audio;
        else if (cat == QStringLiteral("playlist") || cat == QStringLiteral("playlists"))
            bucket = &cachedExtensions().playlist;
        if (!bucket)
            continue;
        for (const QString &ext : *bucket) {
            if (!selected.contains(ext))
                selected.append(ext);
        }
    }
    selected.sort();
    return selected;
}

QString FileAssociations::progId() { return QString::fromLatin1(kProgId); }

QString FileAssociations::progIdForExtension(const QString &ext)
{
    return QString::fromLatin1(groupForExtension(ext).progId);
}

int FileAssociations::iconResourceIdForExtension(const QString &ext)
{
    return groupForExtension(ext).iconResourceId;
}

QString FileAssociations::friendlyTypeNameForExtension(const QString &ext)
{
    return QString::fromLatin1(groupForExtension(ext).friendlyName);
}

bool FileAssociations::isLuminaProgId(const QString &progId)
{
    return progId == QString::fromLatin1(kProgId)
        || progId.startsWith(QStringLiteral("Lumina."));
}

QString FileAssociations::stripHkcuPrefix(const QString &key)
{
    static const QString prefix = QStringLiteral("HKEY_CURRENT_USER\\");
    if (key.startsWith(prefix, Qt::CaseInsensitive))
        return key.mid(prefix.size());
    return key;
}

QString FileAssociations::appId() { return QString::fromLatin1(kAppId); }
QString FileAssociations::friendlyName() { return QStringLiteral("Lumina media player"); }
QString FileAssociations::defaultIconPath() { return QStringLiteral(":/branding/lumina.png"); }

QUrl FileAssociations::settingsUrl()
{
    return QUrl(QStringLiteral("ms-settings:defaultapps?registeredAppUser=%1")
                    .arg(QString::fromLatin1(kAppId)));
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
        if (!current.isEmpty() && !isLuminaProgId(current))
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
        if (!current.isEmpty() && !isLuminaProgId(current))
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

bool FileAssociations::registerDefaults(QString *error, const QStringList &categories)
{
#ifdef Q_OS_WIN
    const auto exe = executablePath();
    if (!QFileInfo::exists(exe)) {
        if (error)
            *error = QStringLiteral("Executable not found: %1").arg(exe);
        return false;
    }
    const auto types = extensionsForCategories(categories);
    if (types.isEmpty()) {
        if (error)
            *error = QStringLiteral("No file types matched the requested categories.");
        return false;
    }

    // 1. Register the legacy ProgID plus each per-format ProgID with its own
    //    embedded Win32 document icon so Explorer displays format-specific icons.
    writeProgId(QString::fromLatin1(kProgId), friendlyName(), 1);
    QSet<QString> writtenProgIds;
    QHash<QString, QString> capabilitiesMap;
    for (const auto &ext : types) {
        const FormatGroup group = groupForExtension(ext);
        const QString pid = QString::fromLatin1(group.progId);
        if (!writtenProgIds.contains(pid)) {
            writeProgId(pid, QString::fromLatin1(group.friendlyName), group.iconResourceId);
            writtenProgIds.insert(pid);
        }
        capabilitiesMap.insert(ext, pid);
    }

    // 2. Applications\Lumina.exe with SupportedTypes: this is what the Open
    //    with dialog and the Default apps list enumerate.
    const QString application = QStringLiteral("Applications\\Lumina.exe");
    writeString(classesKey(application), QStringLiteral("."), AppInfo::displayName());
    writeString(classesKey(application + QStringLiteral("\\DefaultIcon")),
                QStringLiteral("."), appIconReference());
    writeString(classesKey(application + QStringLiteral("\\shell\\open\\command")),
                QStringLiteral("."), openCommand());
    writeValueSet(classesKey(application + QStringLiteral("\\SupportedTypes")), types, QString());

    // 3. RegisteredApplications + Capabilities: the documented pair that puts
    //    the app on Settings > Apps > Default apps (and enables the Windows 11
    //    registeredAppUser=Lumina deep-link).
    writeString(QStringLiteral("HKEY_CURRENT_USER\\Software\\RegisteredApplications"),
                QString::fromLatin1(kAppId),
                QStringLiteral("Software\\%1\\Capabilities").arg(QString::fromLatin1(kAppId)));
    writeString(capabilitiesKey(), QStringLiteral("ApplicationName"), AppInfo::displayName());
    writeString(capabilitiesKey(), QStringLiteral("ApplicationDescription"), friendlyName());
    writeString(capabilitiesKey(), QStringLiteral("ApplicationIcon"), appIconReference());
    writeValueMap(capabilitiesKey(QStringLiteral("FileAssociations")), capabilitiesMap);

    // 4. Claim each extension where Windows still allows it. An existing
    //    per-user choice (UserChoice) is protected by the OS; it is left alone
    //    and reported by pendingTypes().
    for (const auto &ext : types) {
        const QString pid = capabilitiesMap.value(ext);
        writeString(classesKey(ext), QStringLiteral("."), pid);
        writeNone(classesKey(ext + QStringLiteral("\\OpenWithProgids")), pid);
        writeNone(fileExtsKey(ext + QStringLiteral("\\OpenWithProgids")), pid);
    }

    // 5. App Paths makes `start lumina` and the Run dialog find the app.
    writeString(appPathsKey(), QStringLiteral("."), QDir::toNativeSeparators(exe));
    writeString(appPathsKey(), QStringLiteral("Path"),
                QDir::toNativeSeparators(QFileInfo(exe).path()));

    // 6. Clear choices that point at an app which is no longer installed.
    repairDanglingChoices();

    // Tell the shell to re-read associations so the new ProgIDs and icons
    // appear immediately instead of after the next sign-in.
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return true;
#else
    Q_UNUSED(categories);
    if (error)
        *error = QStringLiteral("File associations are only implemented on Windows.");
    return false;
#endif
}

bool FileAssociations::registerContextMenu(QString *error)
{
#ifdef Q_OS_WIN
    const auto exe = executablePath();
    if (!QFileInfo::exists(exe)) {
        if (error)
            *error = QStringLiteral("Executable not found: %1").arg(exe);
        return false;
    }
    for (const QString &key : contextMenuKeys()) {
        writeString(key, QStringLiteral("."), QStringLiteral("Play with Lumina"));
        writeString(key, QStringLiteral("Icon"), appIconReference());
        writeString(key + QStringLiteral("\\command"), QStringLiteral("."), openCommand());
    }
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return true;
#else
    if (error)
        *error = QStringLiteral("Explorer context menu is only implemented on Windows.");
    return false;
#endif
}

bool FileAssociations::unregisterContextMenu(QString *error)
{
#ifdef Q_OS_WIN
    Q_UNUSED(error);
    for (const QString &key : contextMenuKeys())
        deleteKeyTree(key);
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return true;
#else
    if (error)
        *error = QStringLiteral("Explorer context menu is only implemented on Windows.");
    return false;
#endif
}

bool FileAssociations::unregisterDefaults(QString *error)
{
#ifdef Q_OS_WIN
    Q_UNUSED(error);
    const QStringList progIds = allKnownProgIds();
    for (const auto &ext : extensions()) {
        const QString key = classesKey(ext);
        if (isLuminaProgId(readString(key, QStringLiteral("."))))
            clearKey(key);
        QSettings openWith(key + QStringLiteral("\\OpenWithProgids"),
                           QSettings::NativeFormat);
        for (const QString &pid : progIds)
            openWith.remove(pid);
        openWith.sync();

        QSettings extOpenWith(fileExtsKey(ext + QStringLiteral("\\OpenWithProgids")),
                              QSettings::NativeFormat);
        for (const QString &pid : progIds)
            extOpenWith.remove(pid);
        extOpenWith.sync();
    }
    clearKey(classesKey(QStringLiteral("Applications\\Lumina.exe")));
    for (const QString &pid : progIds)
        deleteKeyTree(classesKey(pid));
    deleteKeyTree(capabilitiesKey());

    QSettings registered(QStringLiteral("HKEY_CURRENT_USER\\Software\\RegisteredApplications"),
                         QSettings::NativeFormat);
    registered.remove(QString::fromLatin1(kAppId));
    registered.sync();

    deleteKeyTree(appPathsKey());
    unregisterContextMenu();
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
    return true;
#else
    if (error)
        *error = QStringLiteral("File associations are only implemented on Windows.");
    return false;
#endif
}

void FileAssociations::openDefaultAppsSettings()
{
#ifdef Q_OS_WIN
    // On Windows 11 (build 22000+), the official registeredAppUser deep-link
    // jumps directly to Lumina's Default Apps page with its 1-click "Set default"
    // button for all registered formats.
    if (isWindows11OrLater()) {
        const auto uri = settingsUrl().toString().toStdWString();
        const HINSTANCE res = ShellExecuteW(nullptr, L"open", uri.c_str(), nullptr, nullptr,
                                            SW_SHOWNORMAL);
        if (reinterpret_cast<INT_PTR>(res) > 32)
            return;
    }

    // Windows 10 (or deep-link fallback): use the legacy COM UI entry point.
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
