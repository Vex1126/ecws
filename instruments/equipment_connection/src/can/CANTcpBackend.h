#pragma once

#include "ICANBackend.h"
#include "CANFrame.h"
#include <QtCore/QString>
#include <QtNetwork/QTcpServer>
#include <QtNetwork/QTcpSocket>
#include <QtCore/QQueue>
#include <QtCore/QMutex>
#include <QtCore/QTimer>
#include <QtCore/QPointer>

namespace Ms {

/**
 * @brief CAN 通过 TCP 实现（CANNET-200T 等设备）
 * - 服务端：监听 tcpPort，等待网关连入（原行为）
 * - 客户端：当 remoteHost 非空时，主动连接 remoteHost:tcpPort（设备作 TCP 服务端的场景）
 */
class CANTcpBackend : public QObject, public ICANBackend
{
    Q_OBJECT
public:
    /// 服务端：监听 port
    explicit CANTcpBackend(quint16 port = 4005, QObject *parent = nullptr);
    /// 客户端：连接 remoteHost:remotePort
    CANTcpBackend(const QString &remoteHost, quint16 remotePort, QObject *parent = nullptr);
    ~CANTcpBackend() override;

    bool init() override;
    void abort() override;
    void sendData(const QByteArray &data, uint32_t id = 0) override;
    bool isConnected() const override;

    /// init() 已调用且会话仍有效：客户端处于 DNS/握手，或服务端已在 listen；此时禁止再次 init() 以免 dispose
    bool shouldSkipDuplicateInit() const;
    /// 未连通时的可读原因（含 QTcpSocket::errorString），供界面提示
    QString connectionDiagnostic() const;
    /// 最近一次 QAbstractSocket::SocketError 数值（如 7=NetworkError），未出错为 -1
    int lastSocketErrorCode() const { return m_lastSocketErrorCode; }

signals:
    void frameReceived(const Ms::CANFrame &frame);
    /// TCP 原始字节流（用于 Workstation HDLC 直接透传调试/解帧）
    void rawBytesReceived(const QByteArray &bytes);
    void frameSent(const Ms::CANFrame &frame);
    void connectionChanged(bool connected);
    void logMessage(const QString &category, const QString &content,
                    const QString &detail, const QString &severity);
    /// 下位机 JSON 遥测（魔数 0xFE 0xFE + 大端长度 + UTF-8 JSON，含 "ms"/"lc" 对象）。用 QString 传递避免 QJsonObject 在队列连接中未注册。
    void telemetryJsonReceived(const QString &jsonUtf8);

private slots:
    void onNewConnection();
    void onClientConnected();
    void onReadyRead();
    void onDisconnected();
    void onError(QAbstractSocket::SocketError error);
    void processSendQueue();

private:
    void processReceivedBuffer();

    bool m_clientMode = false;
    QString m_remoteHost;
    quint16 m_port;
    QPointer<QTcpServer> m_server = nullptr;
    QPointer<QTcpSocket> m_client = nullptr;
    QByteArray m_readBuffer;
    QQueue<CANFrame> m_sendQueue;
    QMutex m_sendMutex;
    QTimer *m_sendTimer = nullptr;
    bool m_aborted = false;
    QString m_lastErrorText;
    int m_lastSocketErrorCode = -1;
};

} // namespace Ms
