#pragma once

#include "CANFrame.h"
#include "ICANBackend.h"
#include <QtCore/QObject>
#include <QtCore/QString>
#include <functional>
#include <memory>

namespace Ms {

class CANTcpBackend;

/**
 * @brief CAN 通信管理单例
 * 支持多种后端：TCP(CanNet)、PCI 等
 * 源自 ICP-MS Team-Net-MEF Communication.cs (CAN)
 */
class CANManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(quint64 rxFrameCount READ rxFrameCount NOTIFY trafficStatsChanged)
    Q_PROPERTY(quint64 txFrameCount READ txFrameCount NOTIFY trafficStatsChanged)
public:
    enum class BackendType {
        Tcp = 0,   // CANNET-200T 等 TCP 网关
        Pci = 1,   // PCI-CAN 卡
        PciE = 2,
        ADLink = 3,
        Pci9810 = 4
    };
    Q_ENUM(BackendType)

    static CANManager *instance();

    /// @param tcpRemoteHost 非空时 TCP 为客户端模式，连接该主机；为空则监听 tcpPort（服务端）
    bool init(BackendType type = BackendType::Tcp, quint16 tcpPort = 4005,
              const QString &tcpRemoteHost = QString());
    void dispose();
    void sendData(const QByteArray &data, uint32_t id = 0);

    bool isConnected() const;
    /// 与 CANTcpBackend::shouldSkipDuplicateInit() 一致，供传输层避免重复 init
    bool shouldSkipDuplicateInit() const;
    /// TCP 未建立时由 CANTcpBackend 提供可读原因（错误串、状态）
    QString tcpConnectionDiagnostic() const;
    /// 最近一次 QTcpSocket 错误码（如 QAbstractSocket::NetworkError），无错误为 -1
    int tcpLastSocketErrorCode() const;
    BackendType currentBackendType() const { return m_backendType; }

    quint64 rxFrameCount() const { return m_rxCount; }
    quint64 txFrameCount() const { return m_txCount; }

    /// 端口 / 后端类型等（用于状态文案）
    QString connectionSummary() const;
    /// 一行实时通信状态（供设备列表 / 详情）
    QString liveTrafficLine() const;

    /// 当前为 TCP 后端时非空；调试用
    CANTcpBackend *tcpBackend() const;

    /// 在 equipment_can 与插件跨 DLL 时，对 CANTcpBackend::telemetryJsonReceived 的 QObject::connect 可能失败；改为在同 DLL 内回调
    using TelemetryJsonHandler = std::function<void(const QString &)>;
    void setTelemetryJsonHandler(TelemetryJsonHandler handler);
    void clearTelemetryJsonHandler();

signals:
    void frameReceived(const Ms::CANFrame &frame);
    /// TCP 原始字节流（用于 Workstation 协议按字节流解帧）
    void rawBytesReceived(const QByteArray &bytes);
    void frameSent(const Ms::CANFrame &frame);
    void connectionChanged(bool connected);
    void logMessage(const QString &category, const QString &content,
                    const QString &detail, const QString &severity);
    void trafficStatsChanged();
    void telemetryJsonReceived(const QString &jsonUtf8);

private:
    explicit CANManager(QObject *parent = nullptr);
    ~CANManager() override;

    void connectBackendSignals();

    static CANManager *s_instance;
    std::unique_ptr<ICANBackend> m_backend;
    BackendType m_backendType = BackendType::Tcp;
    quint16 m_tcpPort = 0;
    QString m_tcpRemoteHost;
    quint64 m_rxCount = 0;
    quint64 m_txCount = 0;
    TelemetryJsonHandler m_telemetryJsonHandler;
};

} // namespace Ms
