#include "DaemonIpcClient.h"
#include "ipc/IPCClient.h"
#include "ipc/MessageDef.h"
#include "config/DaemonIdentityLoader.h"
#include <QCoreApplication>
#include <QDateTime>
#include "LoggerDll.h"

DaemonIpcClient::DaemonIpcClient(const QString& localProcessName, QObject* parent)
    : QObject(parent)
    , m_localProcessName(localProcessName)
    , m_client(nullptr)
{
}

DaemonIpcClient::~DaemonIpcClient()
{
    disconnectFromDaemon();
}

bool DaemonIpcClient::connectToDaemon()
{
    if (m_client) {
        return true;
    }

    m_client = new IPCClient(this);
    connect(m_client, &IPCClient::messageReceived,
            this, &DaemonIpcClient::onMessageReceived);
    connect(m_client, &IPCClient::connected,
            this, &DaemonIpcClient::onConnected);
    connect(m_client, &IPCClient::disconnected,
            this, &DaemonIpcClient::onDisconnected);

    const QString serverName = DaemonIdentityLoader::loadFromAppDir().ipcServerName;
    if (!m_client->connectToServer(serverName.toUtf8().constData())) {
        Logger_WarnM("system", "DaemonIpcClient", "Failed to connect to daemon IPC server");
        delete m_client;
        m_client = nullptr;
        return false;
    }

    Logger_InfoM("system", "DaemonIpcClient", "Connected to daemon IPC server");
    return true;
}

void DaemonIpcClient::disconnectFromDaemon()
{
    if (m_client) {
        m_client->disconnectFromServer();
        m_client->deleteLater();
        m_client = nullptr;
    }
}

bool DaemonIpcClient::sendRegister(const QString& processName, qint64 osPid)
{
    if (!m_client || !m_client->isConnected()) {
        return false;
    }
    QJsonObject payload;
    payload[QStringLiteral("command")] = QStringLiteral("register");
    payload[QStringLiteral("processName")] = processName;
    payload[QStringLiteral("osPid")] = static_cast<qint64>(osPid);

    IPCMessage message;
    message.fromProcessName = m_localProcessName;
    message.toProcessName = ipcDaemonProcessName();
    message.messageType = MessageType::ControlCommand;
    message.payload = payload;

    return m_client->sendMessage(message);
}

bool DaemonIpcClient::sendHeartbeat()
{
    if (!m_client || !m_client->isConnected()) {
        return false;
    }

    QJsonObject payload;
    payload[QStringLiteral("timestampMs")] = static_cast<qint64>(QDateTime::currentMSecsSinceEpoch());
    payload[QStringLiteral("sequence")] = static_cast<qint64>(m_heartbeatSequence++);
    payload[QStringLiteral("pid")] = QCoreApplication::applicationPid();

    IPCMessage message;
    message.fromProcessName = m_localProcessName;
    message.toProcessName = ipcDaemonProcessName();
    message.messageType = MessageType::Heartbeat;
    message.payload = payload;

    return m_client->sendMessage(message);
}

void DaemonIpcClient::onMessageReceived(const IPCMessage& message)
{
    emit messageReceived(message);
}

void DaemonIpcClient::onConnected()
{
    emit connected();
}

void DaemonIpcClient::onDisconnected()
{
    emit disconnected();
}
