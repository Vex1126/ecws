#ifndef DAEMON_IPC_CLIENT_H
#define DAEMON_IPC_CLIENT_H

#include <QObject>
#include "ipc/IPCClient.h"
#include "ipc/MessageDef.h"

/**
 * @brief 守护进程IPC客户端
 * 用于子进程与主守护进程之间的通信
 */
class DaemonIpcClient : public QObject
{
    Q_OBJECT

public:
    /// localProcessName：本进程在 processes.json 中的 name
    explicit DaemonIpcClient(const QString& localProcessName, QObject* parent = nullptr);
    ~DaemonIpcClient();

    bool connectToDaemon();
    void disconnectFromDaemon();

    /// 子进程向 daemon 注册
    bool sendRegister(const QString& processName, qint64 osPid);

    /// 发送心跳到主守护进程
    bool sendHeartbeat();

signals:
    void connected();
    void disconnected();
    void messageReceived(const IPCMessage& message);

private slots:
    void onMessageReceived(const IPCMessage& message);
    void onConnected();
    void onDisconnected();

private:
    QString m_localProcessName;
    IPCClient* m_client;
    quint64 m_heartbeatSequence = 0;
};

#endif // DAEMON_IPC_CLIENT_H
