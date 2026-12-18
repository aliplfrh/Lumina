#include "Associations.h"

#include "AppInfo.h"
#include "FileAssociations.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QTextStream>

/* Thin CLI wrapper used by the installer and scripts/register-defaults.ps1.
   All registry work lives in FileAssociations so the in-app
   Settings > Default apps pane and this path cannot drift apart. */

namespace Associations {

QString exePath()
{
    return QCoreApplication::applicationFilePath();
}

bool registerForCurrentUser(QTextStream &out, QTextStream &err,
                            const QStringList &categories)
{
    QString error;
    if (!FileAssociations::registerDefaults(&error, categories)) {
        err << error << Qt::endl;
        return false;
    }
    const int registeredCount = FileAssociations::extensionsForCategories(categories).size();
    const auto pendingTypes = FileAssociations::pendingTypes();
    const auto pending = pendingTypes.size();
    out << "Registered Lumina for " << registeredCount << " file types";
    if (!categories.isEmpty())
        out << " (" << categories.join(", ") << ")";
    out << Qt::endl;
    out << "Executable: " << QDir::toNativeSeparators(exePath()) << Qt::endl;
    if (pending > 0) {
        out << pending << " file type(s) not confirmed for Lumina: "
            << pendingTypes.join(' ') << Qt::endl;
        out << "Windows only lets the user change those: Settings > Apps > "
               "Default apps > Lumina" << Qt::endl;
    }
    return true;
}

bool unregisterForCurrentUser(QTextStream &out)
{
    QString error;
    if (!FileAssociations::unregisterDefaults(&error)) {
        out << error << Qt::endl;
        return false;
    }
    out << "Unregistered Lumina file associations." << Qt::endl;
    return true;
}

bool registerContextMenu(QTextStream &out, QTextStream &err)
{
    QString error;
    if (!FileAssociations::registerContextMenu(&error)) {
        err << error << Qt::endl;
        return false;
    }
    out << "Registered 'Play with Lumina' Explorer context menu." << Qt::endl;
    return true;
}

bool unregisterContextMenu(QTextStream &out)
{
    QString error;
    if (!FileAssociations::unregisterContextMenu(&error)) {
        out << error << Qt::endl;
        return false;
    }
    out << "Removed 'Play with Lumina' Explorer context menu." << Qt::endl;
    return true;
}

} // namespace Associations
