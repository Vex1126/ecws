#include "EquipmentRuntimeFactory.h"
#include "CanManagerTransport.h"

namespace Ms {

EquipmentRuntimeFactory::EquipmentRuntimeFactory(QObject *parent)
    : QObject(parent)
{
}

std::unique_ptr<ITransport> EquipmentRuntimeFactory::createTransport(const TransportOptions &options) const
{
    auto backendType = static_cast<CANManager::BackendType>(options.canBackendType);
    return std::make_unique<CanManagerTransport>(CANManager::instance(), backendType, options.tcpPort,
                                                 options.tcpRemoteHost);
}

} // namespace Ms
