#pragma once

#include "ITransport.h"
#include "../can/CANManager.h"
#include <QtCore/QObject>
#include <QtCore/QString>
#include <memory>

namespace Ms {

struct TransportOptions {
    int canBackendType = 0;
    quint16 tcpPort = 4005;
    /// 非空则 TCP 客户端连接该主机；空则监听 tcpPort
    QString tcpRemoteHost;
};

/**
 * @brief 运行时组装工厂（阶段一骨架）
 * 当前默认创建基于 CANManager 的传输实现。
 */
class EquipmentRuntimeFactory : public QObject
{
    Q_OBJECT
public:
    explicit EquipmentRuntimeFactory(QObject *parent = nullptr);
    ~EquipmentRuntimeFactory() override = default;

    std::unique_ptr<ITransport> createTransport(const TransportOptions &options) const;
};

} // namespace Ms
