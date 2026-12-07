#include "SingleInstance.h"

#include <QCryptographicHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QLocalSocket>

namespace {

QByteArray encodePayload(const QStringList &files)
{
    QJsonArray list;
    for (const QString &f : files)
        list.append(f);
    QJsonObject obj;
    obj.insert(QStringLiteral("files"), list);
    obj.insert(QStringLiteral("activate"), true);
    return QJsonDocument(obj).toJson(QJsonDocument::Compact) + '\n';
}

QStringList decodePayload(const QByteArray &data)
{
    const QJsonDocument doc = QJsonDocument::fromJson(data.trimmed());
    if (!doc.isObject())
        return {};
    const QJsonArray arr = doc.object().value(QStringLiteral("files")).toArray();
    QStringList files;
    files.reserve(arr.size());
    for (const QJsonValue &v : arr) {
        if (v.isString() && !v.toString().isEmpty())
            files.append(v.toString());
    }
    return files;
}

} // namespace

SingleInstance::SingleInstance(const QString &serverName, QObject *parent)
    : QObject(parent)
    , m_serverName(serverName.isEmpty() ? defaultServerName() : serverName)
{
}

SingleInstance::~SingleInstance()
{
    stopServer();
}

QString SingleInstance::defaultServerName()
{
    QString user = qEnvironmentVariable("USERNAME");
    if (user.isEmpty())
        user = qEnvironmentVariable("USER");
    if (user.isEmpty())
        user = QStringLiteral("default");
    const QByteArray digest = QCryptographicHash::hash(user.toLower().toUtf8(),
                                                       QCryptographicHash::Sha1).toHex();
    return QStringLiteral("Lumina_SingleInstance_") + QString::fromLatin1(digest.left(12));
}

bool SingleInstance::sendToPrimary(const QStringList &files, int timeoutMs) const
{
    QLocalSocket socket;
    socket.connectToServer(m_serverName, QIODevice::ReadWrite);
    if (!socket.waitForConnected(timeoutMs))
        return false;

    const QByteArray payload = encodePayload(files);
    const qint64 written = socket.write(payload);
    if (written != payload.size())
        return false;
    socket.flush();
    socket.waitForBytesWritten(timeoutMs);
    // Keep the Windows named pipe open until the primary reads the payload or
    // closes its end; closing immediately can drop unread bytes in the pipe.
    socket.waitForReadyRead(timeoutMs);
    socket.disconnectFromServer();
    return true;
}

bool SingleInstance::startServer()
{
    if (m_server && m_server->isListening())
        return true;

    if (!m_server) {
        m_server = new QLocalServer(this);
        m_server->setSocketOptions(QLocalServer::UserAccessOption);
        connect(m_server, &QLocalServer::newConnection, this, &SingleInstance::handleConnection);
    }

    if (m_server->listen(m_serverName))
        return true;

    // A crashed prior instance may have left a dead socket behind. Verify that
    // nobody answers before reclaiming the name.
    QLocalSocket probe;
    probe.connectToServer(m_serverName, QIODevice::WriteOnly);
    if (probe.waitForConnected(150)) {
        probe.disconnectFromServer();
        return false;
    }

    QLocalServer::removeServer(m_serverName);
    return m_server->listen(m_serverName);
}

void SingleInstance::stopServer()
{
    if (!m_server)
        return;
    if (m_server->isListening())
        m_server->close();
}

void SingleInstance::handleConnection()
{
    while (m_server && m_server->hasPendingConnections()) {
        QLocalSocket *client = m_server->nextPendingConnection();
        if (!client)
            continue;

        auto buffer = std::make_shared<QByteArray>();
        auto dispatched = std::make_shared<bool>(false);
        auto dispatch = [this, client, buffer, dispatched]() {
            if (*dispatched)
                return;
            *dispatched = true;
            emit activationRequested(decodePayload(*buffer));
            if (client->state() == QLocalSocket::ConnectedState) {
                client->write("OK\n");
                client->flush();
                client->disconnectFromServer();
            }
            client->deleteLater();
        };

        auto consume = [client, buffer, dispatch]() {
            buffer->append(client->readAll());
            if (buffer->contains('\n'))
                dispatch();
        };

        connect(client, &QLocalSocket::readyRead, this, consume);
        connect(client, &QLocalSocket::disconnected, this, [client, buffer, dispatch]() {
            buffer->append(client->readAll());
            dispatch();
        });

        // Drain any bytes that already arrived before the signals were connected.
        if (client->bytesAvailable() > 0)
            consume();
        else if (client->state() == QLocalSocket::UnconnectedState)
            dispatch();
    }
}
