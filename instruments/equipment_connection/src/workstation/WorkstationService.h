#pragma once

#include "../architecture/ITransport.h"
#include "WorkstationProtocolClient.h"

#include <QtCore/QObject>
#include <QtCore/QQueue>
#include <QtCore/QTimer>
#include <QtCore/QUuid>

namespace Ms {

class WorkstationService : public QObject
{
    Q_OBJECT
public:
    explicit WorkstationService(QObject *parent = nullptr);

    void setTransport(ITransport *transport);
    bool openSession();
    void closeSession();
    /// 仅解除绑定并清空队列，不关闭底层 transport（与 EquipmentPluginLoader 共用 CAN/TCP 时在 shutdown 中调用）
    void detachTransport();
    bool isSessionOpen() const;

    QString requestVersion(int timeoutMs = 3000);
    QString start(int timeoutMs = 3000);
    QString pause(int timeoutMs = 3000);
    QString stop(int timeoutMs = 3000);
    QString runCommand(const QString &command, int timeoutMs = 5000);
    /// DataRequest 仅含 length；start 为 API 占位，当前不写入报文（见 workstation_.proto）。
    QString readData(int start = 0, int length = 100, int timeoutMs = 3000);
    QString getConfigure(int timeoutMs = 3000);
    QString setDhcp(int dhcp, int timeoutMs = 3000);
    QString setEthernet(const QString &hostname, const QString &ipaddr, const QString &submask,
                        const QString &gateway, int timeoutMs = 3000);
    QString reset(bool toBootloader, int timeoutMs = 5000);
    QString erase(quint32 startAddr, quint32 length, int timeoutMs = 15000);
    QString programLine(const QString &hexLine, int timeoutMs = 3000);
    QString applyConfigure(const Workstation::ConfigureMessage &configure, int timeoutMs = 3000);

    /// 是否与 pyWorkshop Workstation.py 一致：收到 LinkHostResponse 后，在必要时发送 LinkConnectRequest 抢占会话。
    void setLinkTakeoverEnabled(bool enabled);
    /// 与 Python 构造函数中的 `address`（TCP 连接目标串）对齐，用于 `active_host != self.address` 判断。
    void setLinkIdentityAddress(const QString &address);

signals:
    void sessionStateChanged(bool opened);
    void statusUpdated(const Workstation::StatusResponseMessage &status);
    void versionReceived(const Workstation::VersionResponseMessage &version);
    void commandResponseReceived(const QString &response);
    void logReceived(int level, const QString &message);
    void dataReceived(const Workstation::DataResponse &data);
    void configureReceived(const Workstation::ConfigureMessage &configure);
    void requestFinished(const QString &requestId, bool success, const QString &message);

private:
    struct PendingRequest {
        QString id;
        Workstation::Message request;
        int timeoutMs = 3000;
        QList<Workstation::MessageType> expectedTypes;
        bool waitUntilCompleted = true;
        bool acceptedSeen = false;
        int acceptedOsTick = -1;
    };

    QString enqueueRequest(const Workstation::Message &message, const QList<Workstation::MessageType> &expectedTypes,
                          int timeoutMs, bool waitUntilCompleted);
    void trySendNext();
    void completeCurrent(bool success, const QString &message);
    void onIncomingBytes(const QByteArray &bytes);
    void dispatchIncomingMessage(const Workstation::Message &message);
    QString explainResponseCode(int code) const;
    void sendLinkConnectRequest(const QString &activeHostAddress);

    // transport 由未连接变为已连接时，尝试发送队列里的待处理请求
    void onTransportStateChanged(bool opened);

    ITransport *m_transport = nullptr;
    WorkstationProtocolClient m_protocol;
    QQueue<PendingRequest> m_queue;
    bool m_hasInflight = false;
    PendingRequest m_current;
    QTimer m_timeoutTimer;

    bool m_linkTakeoverEnabled = true;
    QString m_linkIdentityAddress;
};

} // namespace Ms
