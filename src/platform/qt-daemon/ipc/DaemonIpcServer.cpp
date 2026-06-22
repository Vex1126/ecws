#include "DaemonIpcServer.h"
#include "registry/ProcessRegistry.h"
#include "ui/ConnectionStatusModel.h"
#include "ipc/IPCServer.h"
#include "ipc/MessageDef.h"
#include "config/DaemonIdentityLoader.h"
#include <QJsonObject>
#include <QLocalSocket>
#include "LoggerDll.h"
#include <exception>

DaemonIpcServer::DaemonIpcServer(ProcessRegistry* registry, QObject* parent)
    : QObject(parent)
    , m_registry(registry)
    , m_ipcServer(nullptr)
    , m_connectionStatusModel(nullptr)
{
}

DaemonIpcServer::~DaemonIpcServer()
{
    stop();
}

bool DaemonIpcServer::start()
{
    if (m_ipcServer) {
        return true;
    }

    m_ipcServer = new IPCServer(this);
    const QString serverName = m_ipcServerName.isEmpty()
        ? DaemonIdentityLoader::loadFromAppDir().ipcServerName
        : m_ipcServerName;
    if (!m_ipcServer->startServer(serverName.toUtf8().constData())) {
        Logger_ErrorM("system", "DaemonIpcServer", "Failed to start daemon IPC server");
        return false;
    }

    connect(m_ipcServer, &IPCServer::messageReceived,
            this, &DaemonIpcServer::onMessageReceived);
    connect(m_ipcServer, &IPCServer::clientConnected,
            this, &DaemonIpcServer::onClientConnected);
    connect(m_ipcServer, &IPCServer::clientDisconnected,
            this, &DaemonIpcServer::onClientDisconnected);

    Logger_InfoM("system", "DaemonIpcServer", "Daemon IPC server started");
    return true;
}

void DaemonIpcServer::stop()
{
    if (m_ipcServer) {
        m_ipcServer->stopServer();
        m_ipcServer->deleteLater();
        m_ipcServer = nullptr;
    }
}

void DaemonIpcServer::onMessageReceived(QLocalSocket* client, const IPCMessage& message)
{
    if (message.messageType == MessageType::Heartbeat) {
        return;
    }
    try {
        switch (message.messageType) {
        case MessageType::ProcessControl:
            handleControlRequest(client, message);
            break;
        case MessageType::ControlCommand: {
            QJsonObject payload = message.payload;
            QString command = payload["command"].toString();
            if (command == "register") {
                handleRegisterRequest(client, message);
            } else if (command == "shutdown") {
                Logger_InfoM("system", "DaemonIpcServer", "Daemon: shutdown requested from Primary (full shutdown)");
                emit shutdownRequested();
            } else if (command == "show_ui" || command == "hide_ui") {
                const QString processName = payload.value(QStringLiteral("process")).toString();
                const bool visible = payload.value(QStringLiteral("visible")).toBool(command == "show_ui");
                if (!processName.isEmpty()) {
                    Logger_InfoM("system", "DaemonIpcServer", "UI visibility request: %s visible=%d",
                        qPrintable(processName), visible ? 1 : 0);
                    emit processUiVisibilityRequested(processName, visible);
                }
            } else {
                handleControlRequest(client, message);
            }
            break;
        }
        default:
            Logger_WarnM("system", "DaemonIpcServer", "unhandled message type: %d", static_cast<int>(message.messageType));
            break;
        }
    } catch (const std::exception& e) {
        Logger_WarnM("system", "DaemonIpcServer", "onMessageReceived exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "DaemonIpcServer", "onMessageReceived unknown exception");
    }
}

void DaemonIpcServer::onClientConnected(QLocalSocket* client)
{
    Q_UNUSED(client)
}

void DaemonIpcServer::sendUiVisibilityToProcess(const QString& processName, bool visible)
{
    QLocalSocket* client = m_processNameToClient.value(processName);
    if (!client || !m_ipcServer)
        return;
    IPCMessage msg;
    msg.fromProcessName = ipcDaemonProcessName();
    msg.toProcessName.clear();
    msg.messageType = MessageType::UiVisibility;
    msg.payload[QStringLiteral("visible")] = visible;
    m_ipcServer->sendMessage(client, msg);
}

void DaemonIpcServer::onClientDisconnected(QLocalSocket* client)
{
    try {
        QString name = m_clientToProcessName.take(client);
        if (!name.isEmpty())
            m_processNameToClient.remove(name);
        if (m_connectionStatusModel && !name.isEmpty()) {
            m_connectionStatusModel->updateStatus(name, "Disconnected");
        }
    } catch (const std::exception& e) {
        Logger_WarnM("system", "DaemonIpcServer", "onClientDisconnected exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "DaemonIpcServer", "onClientDisconnected unknown exception");
    }
}

void DaemonIpcServer::handleRegisterRequest(QLocalSocket* client, const IPCMessage& message)
{
    try {
        QJsonObject payload = message.payload;
        QString processName = payload["processName"].toString();
        qint64 osPid = static_cast<qint64>(payload["osPid"].toVariant().toULongLong());

        m_clientToProcessName[client] = processName;
        m_processNameToClient[processName] = client;
        if (m_connectionStatusModel) {
            m_connectionStatusModel->updateStatus(processName, "Connected");
        }
        Logger_InfoM("system", "DaemonIpcServer", "Daemon IPC: process registered: %s PID: %lld",
            qPrintable(processName), static_cast<long long>(osPid));
        emit processRegisterRequested(processName, osPid);
    } catch (const std::exception& e) {
        Logger_WarnM("system", "DaemonIpcServer", "handleRegisterRequest exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "DaemonIpcServer", "handleRegisterRequest unknown exception");
    }
}

void DaemonIpcServer::handleControlRequest(QLocalSocket* client, const IPCMessage& message)
{
    Q_UNUSED(client)
    QJsonObject payload = message.payload;
    QString processName = payload["process"].toString();
    QString commandStr = payload["command"].toString();

    ProcessControlCommand command = ProcessControlCommand::Status;
    if (commandStr == "start") {
        command = ProcessControlCommand::Start;
    } else if (commandStr == "stop") {
        command = ProcessControlCommand::Stop;
    } else if (commandStr == "restart") {
        command = ProcessControlCommand::Restart;
    }

    Logger_InfoM("system", "DaemonIpcServer", "Process control request: %s command: %s",
        qPrintable(processName), qPrintable(commandStr));
    emit processControlRequested(processName, command);
}

void DaemonIpcServer::handleStatusQuery(QLocalSocket* client, const IPCMessage& message)
{
    QJsonObject response;
    response["status"] = "ok";

    IPCMessage reply;
    reply.fromProcessName = ipcDaemonProcessName();
    reply.toProcessName = message.fromProcessName;
    reply.messageType = MessageType::StatusReport;
    reply.payload = response;

    m_ipcServer->sendMessage(client, reply);
}
