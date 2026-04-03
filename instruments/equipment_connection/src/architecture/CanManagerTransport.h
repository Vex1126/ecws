#pragma once

#include "ITransport.h"
#include "../can/CANManager.h"
#include <QtCore/QString>

namespace Ms {

/**
 * @brief 默认传输实现：复用既有 CANManager（不改变现有行为）
 */
class CanManagerTransport final : public ITransport
{
    Q_OBJECT
public:
    CanManagerTransport(CANManager *manager, CANManager::BackendType backendType, quint16 tcpPort,
                        const QString &tcpRemoteHost = QString(), QObject *parent = nullptr);

    bool open() override;
    void close() override;
    bool isOpen() const override;
    bool hasPendingOpen() const override;
    void write(const QByteArray &payload, uint32_t frameId = 0) override;

private:
    CANManager *m_manager = nullptr;
    CANManager::BackendType m_backendType = CANManager::BackendType::Tcp;
    quint16 m_tcpPort = 4005;
    QString m_tcpRemoteHost;
};

} // namespace Ms
