#ifndef DAEMON_IPC_SERVER_H
#define DAEMON_IPC_SERVER_H

#include <QObject>
#include <QHash>
#include <QMap>
#include "ipc/IPCServer.h"
#include "ipc/MessageDef.h"

class ProcessRegistry;
class QLocalSocket;
class ConnectionStatusModel;

/**
 * @brief 守护进程IPC服务器
 * 接收进程注册和控制请求
 */
class DaemonIpcServer : public QObject
{
    Q_OBJECT

public:
    explicit DaemonIpcServer(ProcessRegistry* registry, QObject* parent = nullptr);
    ~DaemonIpcServer();

    bool start();
    void stop();

    void setIpcServerName(const QString& name) { m_ipcServerName = name; }
    QString ipcServerName() const { return m_ipcServerName; }
    
    // 获取IPCServer实例（用于共享）
    IPCServer* ipcServer() const { return m_ipcServer; }

    /// 设置连接状态模型（主进程内显示 device/primary/data 连接用），由 IPC 的 register/断开 驱动更新
    void setConnectionStatusModel(ConnectionStatusModel* model) { m_connectionStatusModel = model; }

    /// 向已注册的子进程发送界面显隐指令（仅 master 上对已连接的 IPC 客户端有效）
    void sendUiVisibilityToProcess(const QString& processName, bool visible);

signals:
    void processRegisterRequested(const QString& processName, qint64 osPid);
    void processControlRequested(const QString& processName, ProcessControlCommand command);
    void processUiVisibilityRequested(const QString& processName, bool visible);
    void shutdownRequested();

private slots:
    void onMessageReceived(QLocalSocket* client, const IPCMessage& message);
    void onClientConnected(QLocalSocket* client);
    void onClientDisconnected(QLocalSocket* client);

private:
    void handleRegisterRequest(QLocalSocket* client, const IPCMessage& message);
    void handleControlRequest(QLocalSocket* client, const IPCMessage& message);
    void handleStatusQuery(QLocalSocket* client, const IPCMessage& message);

    ProcessRegistry* m_registry;
    IPCServer* m_ipcServer;
    ConnectionStatusModel* m_connectionStatusModel;
    QString m_ipcServerName;
    QMap<QLocalSocket*, QString> m_clientToProcessName;
    QHash<QString, QLocalSocket*> m_processNameToClient;
};

#endif // DAEMON_IPC_SERVER_H
