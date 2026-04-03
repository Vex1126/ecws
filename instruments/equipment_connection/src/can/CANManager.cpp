#include "CANManager.h"
#include "CANTcpBackend.h"
#include <QtCore/QDebug>

namespace Ms {

CANManager *CANManager::s_instance = nullptr;

CANManager *CANManager::instance()
{
    if (!s_instance)
        s_instance = new CANManager;
    return s_instance;
}

CANManager::CANManager(QObject *parent)
    : QObject(parent)
{
    qRegisterMetaType<Ms::CANFrame>("Ms::CANFrame");
}

CANManager::~CANManager()
{
    dispose();
    s_instance = nullptr;
}

bool CANManager::init(BackendType type, quint16 tcpPort, const QString &tcpRemoteHost)
{
    dispose();

    switch (type) {
    case BackendType::Tcp: {
        m_tcpPort = tcpPort;
        m_tcpRemoteHost = tcpRemoteHost.trimmed();
        CANTcpBackend *tcp = nullptr;
        if (!m_tcpRemoteHost.isEmpty())
            tcp = new CANTcpBackend(m_tcpRemoteHost, tcpPort, nullptr);
        else
            tcp = new CANTcpBackend(tcpPort, nullptr);
        m_backend.reset(tcp);
        break;
    }
    case BackendType::Pci:
    case BackendType::PciE:
    case BackendType::ADLink:
    case BackendType::Pci9810:
        // TODO: 实现 PCI 等后端（依赖 ZlgCan 等原生库）
        emit logMessage("CAN", tr("暂不支持该类型"), QString::number(static_cast<int>(type)), "Error");
        return false;
    }

    m_backendType = type;
    connectBackendSignals();

    bool ok = m_backend->init();
    if (ok)
        emit connectionChanged(m_backend->isConnected());
    return ok;
}

void CANManager::setTelemetryJsonHandler(TelemetryJsonHandler handler)
{
    m_telemetryJsonHandler = std::move(handler);
}

void CANManager::clearTelemetryJsonHandler()
{
    m_telemetryJsonHandler = {};
}

void CANManager::dispose()
{
    m_telemetryJsonHandler = {};
    if (m_backend) {
        m_backend->abort();
        m_backend.reset();
        m_tcpPort = 0;
        m_tcpRemoteHost.clear();
        m_rxCount = 0;
        m_txCount = 0;
        emit trafficStatsChanged();
        emit connectionChanged(false);
    }
}

void CANManager::sendData(const QByteArray &data, uint32_t id)
{
    if (m_backend)
        m_backend->sendData(data, id);
}

bool CANManager::isConnected() const
{
    return m_backend && m_backend->isConnected();
}

bool CANManager::shouldSkipDuplicateInit() const
{
    auto *tcp = dynamic_cast<CANTcpBackend *>(m_backend.get());
    if (!tcp)
        return false;
    return tcp->shouldSkipDuplicateInit();
}

QString CANManager::tcpConnectionDiagnostic() const
{
    auto *tcp = dynamic_cast<CANTcpBackend *>(m_backend.get());
    if (!tcp)
        return {};
    return tcp->connectionDiagnostic();
}

int CANManager::tcpLastSocketErrorCode() const
{
    auto *tcp = dynamic_cast<CANTcpBackend *>(m_backend.get());
    if (!tcp)
        return -1;
    return tcp->lastSocketErrorCode();
}

void CANManager::connectBackendSignals()
{
    auto *tcp = dynamic_cast<CANTcpBackend *>(m_backend.get());
    if (tcp) {
        connect(tcp, &CANTcpBackend::frameReceived, this, [this](const CANFrame &frame) {
            Q_UNUSED(frame);
            ++m_rxCount;
            emit trafficStatsChanged();
            emit frameReceived(frame);
        });
        connect(tcp, &CANTcpBackend::rawBytesReceived, this, &CANManager::rawBytesReceived);
        connect(tcp, &CANTcpBackend::frameSent, this, [this](const CANFrame &frame) {
            Q_UNUSED(frame);
            ++m_txCount;
            emit trafficStatsChanged();
            emit frameSent(frame);
        });
        connect(tcp, &CANTcpBackend::connectionChanged, this, &CANManager::connectionChanged);
        connect(tcp, &CANTcpBackend::logMessage, this, &CANManager::logMessage);
        connect(tcp, &CANTcpBackend::telemetryJsonReceived, this, [this](const QString &jsonUtf8) {
            emit telemetryJsonReceived(jsonUtf8);
            if (m_telemetryJsonHandler)
                m_telemetryJsonHandler(jsonUtf8);
        });
    }
}

QString CANManager::connectionSummary() const
{
    switch (m_backendType) {
    case BackendType::Tcp:
        if (!m_tcpRemoteHost.isEmpty())
            return tr("TCP 连接 %1:%2").arg(m_tcpRemoteHost).arg(m_tcpPort > 0 ? int(m_tcpPort) : int(4000));
        return tr("TCP 监听端口 %1").arg(m_tcpPort > 0 ? int(m_tcpPort) : int(4005));
    case BackendType::Pci:
        return tr("PCI-CAN");
    case BackendType::PciE:
        return tr("PCIe-CAN");
    case BackendType::ADLink:
        return tr("ADLink");
    case BackendType::Pci9810:
        return tr("PCI9810");
    }
    return tr("未知后端");
}

QString CANManager::liveTrafficLine() const
{
    if (isConnected()) {
        return tr("已连接 · %1 · RX %2 · TX %3")
            .arg(connectionSummary())
            .arg(m_rxCount)
            .arg(m_txCount);
    }
    return tr("未连接 · %1").arg(connectionSummary());
}

CANTcpBackend *CANManager::tcpBackend() const
{
    return dynamic_cast<CANTcpBackend *>(m_backend.get());
}

} // namespace Ms
