#ifndef IPC_SERVER_H
#define IPC_SERVER_H

#include <QObject>
#include <QLocalServer>
#include <QLocalSocket>
#include <QMap>
#include "ipc/MessageDef.h"

/**
 * @brief IPC 服务器
 * 基于 QLocalServer 的本地进程间通信
 */
class IPCServer : public QObject
{
    Q_OBJECT

public:
    explicit IPCServer(QObject* parent = nullptr);
    ~IPCServer();

    bool startServer(const char* serverName);
    void stopServer();
    bool isListening() const;

    void sendMessage(QLocalSocket* client, const IPCMessage& message);

signals:
    void messageReceived(QLocalSocket* client, const IPCMessage& message);
    void clientConnected(QLocalSocket* client);
    void clientDisconnected(QLocalSocket* client);

private slots:
    void onNewConnection();
    void onSocketReadyRead();
    void onSocketDisconnected();
    void onSocketError(QLocalSocket::LocalSocketError error);

private:
    void processBuffer(QLocalSocket* socket, QByteArray& buffer);
    bool parseMessage(const QByteArray& data, IPCMessage& message);

    QLocalServer* m_server;
    QMap<QLocalSocket*, QByteArray> m_clientBuffers;
};

#endif // IPC_SERVER_H
