#ifndef IPC_CLIENT_H
#define IPC_CLIENT_H

#include <QObject>
#include <QLocalSocket>
#include "ipc/MessageDef.h"

/**
 * @brief IPC 客户端
 * 连接到 IPCServer 进行进程间通信
 */
class IPCClient : public QObject
{
    Q_OBJECT

public:
    explicit IPCClient(QObject* parent = nullptr);
    ~IPCClient();

    bool connectToServer(const char* serverName);
    void disconnectFromServer();

    bool isConnected() const;
    bool sendMessage(const IPCMessage& message);

signals:
    void messageReceived(const IPCMessage& message);
    void connected();
    void disconnected();

private slots:
    void onSocketConnected();
    void onSocketDisconnected();
    void onSocketReadyRead();
    void onSocketError(QLocalSocket::LocalSocketError error);

private:
    void processBuffer();
    bool parseMessage(const QByteArray& data, IPCMessage& message);

    QLocalSocket* m_socket;
    QByteArray m_buffer;
};

#endif // IPC_CLIENT_H
