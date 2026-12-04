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

bool registerForCurrentUser(QTextStream &out, QTextStream &err)
{
    QString error;
    if (!FileAssociations::registerDefaults(&error)) {
        err << error << Qt::endl;
        return false;
    }
    const int pending = FileAssociations::pendingCount();
    out << "Registered Lumina for " << FileAssociations::extensions().size()
        << " file types" << Qt::endl;
    out << "Executable: " << QDir::toNativeSeparators(exePath()) << Qt::endl;
    if (pending > 0) {
        out << pending << " file type(s) still open with another app: "
            << FileAssociations::pendingTypes().join(' ') << Qt::endl;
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

} // namespace Associations