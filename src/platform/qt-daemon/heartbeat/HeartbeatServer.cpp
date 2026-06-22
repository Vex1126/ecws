#include "HeartbeatServer.h"
#include "HeartbeatTracker.h"
#include "ipc/IPCServer.h"
#include "ipc/MessageDef.h"
#include <QJsonObject>
#include <QJsonDocument>
#include <QLocalSocket>
#include "LoggerDll.h"
#include <QDateTime>
#include <exception>

HeartbeatServer::HeartbeatServer(HeartbeatTracker* tracker, QObject* parent)
    : QObject(parent)
    , m_tracker(tracker)
    , m_ipcServer(nullptr)
    , m_timeoutCheckTimer(new QTimer(this))
{
    m_timeoutCheckTimer->setSingleShot(false);
    m_timeoutCheckTimer->setInterval(1000);
    connect(m_timeoutCheckTimer, &QTimer::timeout, this, &HeartbeatServer::onCheckTimeout);
}

HeartbeatServer::~HeartbeatServer()
{
    stop();
}

void HeartbeatServer::setMonitoredProcessNames(const QStringList& names)
{
    m_monitoredNames = names;
}

bool HeartbeatServer::start(IPCServer* sharedServer)
{
    if (sharedServer) {
        m_ipcServer = sharedServer;
        connect(m_ipcServer, &IPCServer::messageReceived,
                this, &HeartbeatServer::onMessageReceived);
        m_timeoutCheckTimer->start();
        Logger_InfoM("system", "HeartbeatServer", "Heartbeat server started (using shared IPC server)");
        return true;
    }

    if (m_ipcServer) {
        return true;
    }

    m_ipcServer = new IPCServer(this);
    if (!m_ipcServer->startServer(IPCServerNames::Daemon)) {
        Logger_ErrorM("system", "HeartbeatServer", "Failed to start heartbeat IPC server");
        return false;
    }

    connect(m_ipcServer, &IPCServer::messageReceived,
            this, &HeartbeatServer::onMessageReceived);

    m_timeoutCheckTimer->start();
    Logger_InfoM("system", "HeartbeatServer", "Heartbeat server started");
    return true;
}

void HeartbeatServer::stop()
{
    if (m_timeoutCheckTimer) {
        m_timeoutCheckTimer->stop();
    }

    if (m_ipcServer) {
        disconnect(m_ipcServer, &IPCServer::messageReceived,
                   this, &HeartbeatServer::onMessageReceived);
        if (m_ipcServer->parent() == this) {
            m_ipcServer->deleteLater();
        }
        m_ipcServer = nullptr;
    }

    Logger_InfoM("system", "HeartbeatServer", "Heartbeat server stopped");
}

void HeartbeatServer::onMessageReceived(QLocalSocket* client, const IPCMessage& message)
{
    Q_UNUSED(client)
    try {
        if (message.messageType != MessageType::Heartbeat) {
            return;
        }

        if (!m_tracker) {
            Logger_WarnM("system", "HeartbeatServer", "tracker is null");
            return;
        }

        const QString processName = message.fromProcessName;
        if (processName.isEmpty()) {
            Logger_WarnM("system", "HeartbeatServer", "heartbeat missing fromProcessName");
            return;
        }

        HeartbeatPacket packet;
        packet.processName = processName;
        packet.receiveTime = QDateTime::currentDateTime();

        QJsonObject payload = message.payload;
        if (payload.contains(QStringLiteral("timestampMs"))) {
            packet.timestampMs = static_cast<uint64_t>(payload[QStringLiteral("timestampMs")].toVariant().toULongLong());
        }
        if (payload.contains(QStringLiteral("sequence"))) {
            packet.sequence = static_cast<uint64_t>(payload[QStringLiteral("sequence")].toVariant().toULongLong());
        }
        if (payload.contains(QStringLiteral("pid"))) {
            packet.pid = static_cast<qint64>(payload[QStringLiteral("pid")].toVariant().toLongLong());
        }
        if (payload.contains(QStringLiteral("cpuUsage"))) {
            packet.cpuUsage = payload[QStringLiteral("cpuUsage")].toDouble();
        }
        if (payload.contains(QStringLiteral("memoryUsageMB"))) {
            packet.memoryUsageMB = payload[QStringLiteral("memoryUsageMB")].toDouble();
        }

        m_tracker->recordHeartbeat(processName, packet);
        emit heartbeatReceived(processName, packet);
    } catch (const std::exception& e) {
        Logger_WarnM("system", "HeartbeatServer", "onMessageReceived exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "HeartbeatServer", "onMessageReceived unknown exception");
    }
}

void HeartbeatServer::onCheckTimeout()
{
    try {
        if (!m_tracker) {
            Logger_WarnM("system", "HeartbeatServer", "onCheckTimeout: tracker is null");
            return;
        }

        uint64_t currentMs = getCurrentTimeMs();

        for (const QString& name : m_monitoredNames) {
            if (name.isEmpty())
                continue;
            if (m_tracker->checkTimeout(name, currentMs)) {
                emit heartbeatTimeout(name);
            }
        }
    } catch (const std::exception& e) {
        Logger_WarnM("system", "HeartbeatServer", "onCheckTimeout exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "HeartbeatServer", "onCheckTimeout unknown exception");
    }
}

uint64_t HeartbeatServer::getCurrentTimeMs() const
{
    return static_cast<uint64_t>(QDateTime::currentMSecsSinceEpoch());
}
