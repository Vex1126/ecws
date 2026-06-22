#ifndef HEARTBEAT_SERVER_H
#define HEARTBEAT_SERVER_H

#include <QObject>
#include <QTimer>
#include <QStringList>
#include "HeartbeatTypes.h"
#include "ipc/MessageDef.h"

class HeartbeatTracker;
class IPCServer;
class QLocalSocket;

/**
 * @brief 心跳服务器
 * 接收子进程心跳并转发给 HeartbeatTracker；按配置的进程名检查超时
 */
class HeartbeatServer : public QObject
{
    Q_OBJECT

public:
    explicit HeartbeatServer(HeartbeatTracker* tracker, QObject* parent = nullptr);
    ~HeartbeatServer();

    bool start(IPCServer* sharedServer);
    void stop();

    /// 仅对这些子进程名做超时检测（一般为 processes.json 中启用的非 daemon 条目）
    void setMonitoredProcessNames(const QStringList& names);

signals:
    void heartbeatReceived(const QString& processName, const HeartbeatPacket& packet);
    void heartbeatTimeout(const QString& processName);

private slots:
    void onMessageReceived(QLocalSocket* client, const IPCMessage& message);
    void onCheckTimeout();

private:
    uint64_t getCurrentTimeMs() const;

    HeartbeatTracker* m_tracker;
    IPCServer* m_ipcServer;
    QTimer* m_timeoutCheckTimer;
    QStringList m_monitoredNames;
};

#endif // HEARTBEAT_SERVER_H
