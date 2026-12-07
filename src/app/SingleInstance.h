#pragma once

#include <QObject>
#include <QString>
#include <QStringList>

class QLocalServer;

/* Per-user single-instance IPC over a local socket / named pipe.

   When enabled, a second Lumina process forwards its command-line file paths
   to the already-running instance and exits cleanly, so double-clicking media
   in File Explorer reuses the active window instead of spawning duplicates. */
class SingleInstance : public QObject
{
    Q_OBJECT
public:
    explicit SingleInstance(const QString &serverName = QString(), QObject *parent = nullptr);
    ~SingleInstance() override;

    QString serverName() const { return m_serverName; }

    /* Attempts to hand off `files` to a running primary instance.
       Returns true if a running instance accepted the message. */
    bool sendToPrimary(const QStringList &files, int timeoutMs = 1000) const;

    /* Starts listening as the primary instance. Cleans up a stale endpoint if
       no live process responds on it. */
    bool startServer();
    void stopServer();

signals:
    void activationRequested(const QStringList &files);

private:
    static QString defaultServerName();
    void handleConnection();

    QString m_serverName;
    QLocalServer *m_server = nullptr;
};
