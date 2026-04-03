#include "CanManagerTransport.h"

namespace Ms {

CanManagerTransport::CanManagerTransport(CANManager *manager, CANManager::BackendType backendType, quint16 tcpPort,
                                         const QString &tcpRemoteHost, QObject *parent)
    : ITransport(parent)
    , m_manager(manager)
    , m_backendType(backendType)
    , m_tcpPort(tcpPort)
    , m_tcpRemoteHost(tcpRemoteHost)
{
    if (!m_manager)
        return;

    connect(m_manager, &CANManager::rawBytesReceived, this, [this](const QByteArray &bytes) {
        // 对齐 pyWorkshop/Workstation.py 的 parser：按原始 TCP 字节流持续累积并解 HDLC 包。
        // 这里不再混入 frameReceived 的 13 字节 CAN 窗口数据，避免把同一份数据切碎/重复喂入。
        emit readyRead(bytes);
    });
    connect(m_manager, &CANManager::connectionChanged, this, &CanManagerTransport::stateChanged);
    connect(m_manager, &CANManager::logMessage, this, [this](const QString &, const QString &content,
                                                              const QString &detail, const QString &severity) {
        if (severity.compare(QStringLiteral("Error"), Qt::CaseInsensitive) == 0) {
            const QString message = detail.isEmpty() ? content : QStringLiteral("%1 (%2)").arg(content, detail);
            emit errorOccurred(message);
        }
    });
}

bool CanManagerTransport::open()
{
    if (!m_manager)
        return false;
    return m_manager->init(m_backendType, m_tcpPort, m_tcpRemoteHost);
}

void CanManagerTransport::close()
{
    if (m_manager)
        m_manager->dispose();
}

bool CanManagerTransport::isOpen() const
{
    return m_manager && m_manager->isConnected();
}

bool CanManagerTransport::hasPendingOpen() const
{
    return m_manager && m_manager->shouldSkipDuplicateInit();
}

void CanManagerTransport::write(const QByteArray &payload, uint32_t frameId)
{
    if (m_manager)
        m_manager->sendData(payload, frameId);
}

} // namespace Ms
