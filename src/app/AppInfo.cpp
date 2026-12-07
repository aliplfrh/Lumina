#include "AppInfo.h"

#include <QCoreApplication>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <shobjidl.h>
#endif

QString AppInfo::appUserModelId()
{
    // Must match the AppId used by scripts/register-defaults.ps1 and the
    // installer's [Registry] section, otherwise Windows shows two entries.
    return QStringLiteral("Lumina.Media");
}

QString AppInfo::displayName()
{
    return QStringLiteral("Lumina");
}

QString AppInfo::version() const
{
    return QCoreApplication::applicationVersion();
}

namespace {
QString s_uiFontFamily = QStringLiteral("Inter");
}

QString AppInfo::uiFontFamily()
{
    return s_uiFontFamily;
}

QString AppInfo::initUiFont()
{
    static const char *const kBundledFonts[] = {
        ":/fonts/Inter-Regular.ttf",
        ":/fonts/Inter-Medium.ttf",
        ":/fonts/Inter-SemiBold.ttf",
        ":/fonts/Inter-Bold.ttf",
    };

    QString bundledFamily;
    for (const char *path : kBundledFonts) {
        const int id = QFontDatabase::addApplicationFont(QString::fromLatin1(path));
        if (id >= 0 && bundledFamily.isEmpty()) {
            const QStringList families = QFontDatabase::applicationFontFamilies(id);
            if (!families.isEmpty())
                bundledFamily = families.first();
        }
    }

    const QStringList available = QFontDatabase::families();
    QString primary;
    if (available.contains(QStringLiteral("SF Pro Text"), Qt::CaseInsensitive))
        primary = QStringLiteral("SF Pro Text");
    else if (available.contains(QStringLiteral("SF Pro Display"), Qt::CaseInsensitive))
        primary = QStringLiteral("SF Pro Display");
    else if (!bundledFamily.isEmpty())
        primary = bundledFamily;
    else
        primary = QStringLiteral("Segoe UI Variable Text");

    s_uiFontFamily = primary;

    QFont appFont(primary);
    appFont.setFamilies({
        primary,
        QStringLiteral("Inter"),
        QStringLiteral("Segoe UI Variable Text"),
        QStringLiteral("Segoe UI")
    });
    appFont.setStyleStrategy(QFont::PreferAntialias);
    QGuiApplication::setFont(appFont);
    return primary;
}

void AppInfo::setWindowAppId(quintptr windowHandle)
{
    Q_UNUSED(windowHandle);
#ifdef Q_OS_WIN
    // Process-wide identity: the taskbar groups Lumina windows under one
    // button even when several files are opened from Explorer, and the
    // Start menu / jump list resolve to the same app entry.
    using SetAppIdFn = HRESULT(WINAPI *)(PCWSTR);
    const HMODULE shell = LoadLibraryW(L"shell32.dll");
    if (!shell)
        return;
    const auto setAppId = reinterpret_cast<SetAppIdFn>(
        reinterpret_cast<void *>(GetProcAddress(shell,
                                                "SetCurrentProcessExplicitAppUserModelID")));
    if (setAppId) {
        const auto id = appUserModelId().toStdWString();
        setAppId(id.c_str());
    }
    FreeLibrary(shell);
#endif
}