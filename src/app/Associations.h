#pragma once

#include <QString>
#include <QStringList>

class QTextStream;

/* Thin CLI wrapper around FileAssociations, used by the installer and by
   scripts/register-defaults.ps1 so a fresh install can claim its types without
   launching the player. */
namespace Associations {

QString exePath();
bool registerForCurrentUser(QTextStream &out, QTextStream &err,
                            const QStringList &categories = {});
bool unregisterForCurrentUser(QTextStream &out);
bool registerContextMenu(QTextStream &out, QTextStream &err);
bool unregisterContextMenu(QTextStream &out);

} // namespace Associations
