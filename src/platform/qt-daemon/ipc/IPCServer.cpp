#include "IPCServer.h"
#include <QJsonDocument>
#include <QDataStream>
#include "LoggerDll.h"

IPCServer::IPCServer(QObject* parent)
    : QObject(parent)
    , m_server(new QLocalServer(this))
{
    connect(m_server, &QLocalServer::newConnection,
            this, &IPCServer::onNewConnection);
}

IPCServer::~IPCServer()
{
    stopServer();
}

bool IPCServer::startServer(const char* serverName)
{
    if (m_server->isListening()) {
        return true;
    }

    QLocalServer::removeServer(serverName);
    if (!m_server->listen(serverName)) {
        Logger_ErrorM("system", "IPCServer", "Failed to listen on %s: %s", serverName, qPrintable(m_server->errorString()));
        return false;
    }

    Logger_InfoM("system", "IPCServer", "Listening on %s", serverName);
    return true;
}

bool IPCServer::isListening() const
{
    return m_server && m_server->isListening();
}

void IPCServer::stopServer()
{
    if (m_server->isListening()) {
        m_server->close();
    }
    for (QLocalSocket* socket : m_clientBuffers.keys()) {
        socket->disconnectFromServer();
        socket->deleteLater();
    }
    m_clientBuffers.clear();
}

void IPCServer::sendMessage(QLocalSocket* client, const IPCMessage& message)
{
    if (!client || client->state() != QLocalSocket::ConnectedState) {
        return;
    }

    QJsonObject obj;
    obj[QStringLiteral("fromProcessName")] = message.fromProcessName;
    obj[QStringLiteral("toProcessName")] = message.toProcessName;
    obj[QStringLiteral("messageType")] = static_cast<int>(message.messageType);
    obj[QStringLiteral("payload")] = message.payload;

    QByteArray data = QJsonDocument(obj).toJson(QJsonDocument::Compact);
    QByteArray packet;
    QDataStream stream(&packet, QIODevice::WriteOnly);
    stream.setVersion(QDataStream::Qt_6_0);
    stream << static_cast<quint32>(data.size());
    packet.append(data);

    client->write(packet);
    client->flush();
}

void IPCServer::onNewConnection()
{
    while (m_server->hasPendingConnections()) {
        QLocalSocket* socket = m_server->nextPendingConnection();
        m_clientBuffers[socket] = QByteArray();

        connect(socket, &QLocalSocket::readyRead,
                this, &IPCServer::onSocketReadyRead);
        connect(socket, &QLocalSocket::disconnected,
                this, &IPCServer::onSocketDisconnected);
        connect(socket, &QLocalSocket::errorOccurred,
                this, &IPCServer::onSocketError);

        emit clientConnected(socket);
    }
}

void IPCServer::onSocketReadyRead()
{
    auto* socket = qobject_cast<QLocalSocket*>(sender());
    if (!socket || !m_clientBuffers.contains(socket)) {
        return;
    }

    m_clientBuffers[socket].append(socket->readAll());
    processBuffer(socket, m_clientBuffers[socket]);
}

void IPCServer::onSocketDisconnected()
{
    auto* socket = qobject_cast<QLocalSocket*>(sender());
    if (socket) {
        m_clientBuffers.remove(socket);
        emit clientDisconnected(socket);
        socket->deleteLater();
    }
}

void IPCServer::onSocketError(QLocalSocket::LocalSocketError error)
{
    Q_UNUSED(error)
    auto* socket = qobject_cast<QLocalSocket*>(sender());
    if (socket) {
        Logger_WarnM("system", "IPCServer", "Socket error: %s", qPrintable(socket->errorString()));
    }
}

void IPCServer::processBuffer(QLocalSocket* socket, QByteArray& buffer)
{
    while (buffer.size() >= static_cast<int>(sizeof(quint32))) {
        QDataStream stream(buffer);
        stream.setVersion(QDataStream::Qt_6_0);
        quint32 size;
        stream >> size;

        if (size > 1024 * 1024) {
            Logger_WarnM("system", "IPCServer", "Invalid message size: %u", static_cast<unsigned>(size));
            buffer.clear();
            return;
        }

        int headerSize = sizeof(quint32);
        if (buffer.size() < headerSize + static_cast<int>(size)) {
            return;
        }

        QByteArray data = buffer.mid(headerSize, size);
        buffer.remove(0, headerSize + size);

        IPCMessage message;
        if (parseMessage(data, message)) {
            emit messageReceived(socket, message);
        }
    }
}

bool IPCServer::parseMessage(const QByteArray& data, IPCMessage& message)
{
    QJsonDocument doc = QJsonDocument::fromJson(data);
    if (!doc.isObject()) {
        return false;
    }

    QJsonObject obj = doc.object();
    message.fromProcessName = obj.value(QStringLiteral("fromProcessName")).toString();
    message.toProcessName = obj.value(QStringLiteral("toProcessName")).toString();
    message.messageType = static_cast<MessageType>(obj.value(QStringLiteral("messageType")).toInt(0));
    message.payload = obj.value(QStringLiteral("payload")).toObject();
    return true;
}
