#include "IPCClient.h"
#include <QJsonDocument>
#include <QDataStream>
#include "LoggerDll.h"

IPCClient::IPCClient(QObject* parent)
    : QObject(parent)
    , m_socket(new QLocalSocket(this))
{
    connect(m_socket, &QLocalSocket::connected,
            this, &IPCClient::onSocketConnected);
    connect(m_socket, &QLocalSocket::disconnected,
            this, &IPCClient::onSocketDisconnected);
    connect(m_socket, &QLocalSocket::readyRead,
            this, &IPCClient::onSocketReadyRead);
    connect(m_socket, &QLocalSocket::errorOccurred,
            this, &IPCClient::onSocketError);
}

IPCClient::~IPCClient()
{
    disconnectFromServer();
}

bool IPCClient::connectToServer(const char* serverName)
{
    if (m_socket->state() == QLocalSocket::ConnectedState) {
        return true;
    }

    m_socket->connectToServer(serverName);
    if (!m_socket->waitForConnected(3000)) {
        Logger_WarnM("system", "IPCClient", "Failed to connect to %s: %s", serverName, qPrintable(m_socket->errorString()));
        return false;
    }

    return true;
}

void IPCClient::disconnectFromServer()
{
    if (m_socket->state() != QLocalSocket::UnconnectedState) {
        m_socket->disconnectFromServer();
        if (m_socket->state() != QLocalSocket::UnconnectedState) {
            m_socket->waitForDisconnected(1000);
        }
    }
    m_buffer.clear();
}

bool IPCClient::isConnected() const
{
    return m_socket->state() == QLocalSocket::ConnectedState;
}

bool IPCClient::sendMessage(const IPCMessage& message)
{
    if (!isConnected()) {
        return false;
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

    m_socket->write(packet);
    m_socket->flush();
    return true;
}

void IPCClient::onSocketConnected()
{
    m_buffer.clear();
    emit connected();
}

void IPCClient::onSocketDisconnected()
{
    m_buffer.clear();
    emit disconnected();
}

void IPCClient::onSocketReadyRead()
{
    m_buffer.append(m_socket->readAll());
    processBuffer();
}

void IPCClient::onSocketError(QLocalSocket::LocalSocketError error)
{
    Q_UNUSED(error)
    Logger_WarnM("system", "IPCClient", "Socket error: %s", qPrintable(m_socket->errorString()));
}

void IPCClient::processBuffer()
{
    while (m_buffer.size() >= static_cast<int>(sizeof(quint32))) {
        QDataStream stream(m_buffer);
        stream.setVersion(QDataStream::Qt_6_0);
        quint32 size;
        stream >> size;

        if (size > 1024 * 1024) {
            Logger_WarnM("system", "IPCClient", "Invalid message size: %u", static_cast<unsigned>(size));
            m_buffer.clear();
            return;
        }

        int headerSize = sizeof(quint32);
        if (m_buffer.size() < headerSize + static_cast<int>(size)) {
            return;
        }

        QByteArray data = m_buffer.mid(headerSize, size);
        m_buffer.remove(0, headerSize + size);

        IPCMessage message;
        if (parseMessage(data, message)) {
            emit messageReceived(message);
        }
    }
}

bool IPCClient::parseMessage(const QByteArray& data, IPCMessage& message)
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
