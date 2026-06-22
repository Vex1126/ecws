#ifndef EC_HOST_DEVICE_BRIDGE_H
#define EC_HOST_DEVICE_BRIDGE_H

#include <QJsonArray>
#include <QJsonObject>
#include <QVariantList>
#include <QVariantMap>
#include <QString>

namespace bentchtop::device::services {
class IDeviceService;
}

namespace ec_host::device {

bool isL1DeviceServiceReady(bentchtop::device::services::IDeviceService* service);

QVariantMap l1DeviceToEcManagementRow(const QJsonObject& device, const QString& fallbackIp);
QJsonObject l1DeviceToEcHomeRow(const QJsonObject& device);
QVariantMap l1DeviceToEcActiveRow(const QJsonObject& device);

QVariantList ecManagementDevicesFromL1(bentchtop::device::services::IDeviceService* service,
                                       const QString& fallbackIp);
QJsonArray ecHomeDevicesFromL1(bentchtop::device::services::IDeviceService* service, int limit);
QVariantMap ecActiveDeviceFromL1(bentchtop::device::services::IDeviceService* service,
                                 const QString& preferredSerial);
QVariantList ecOnlineScanResultsFromL1(bentchtop::device::services::IDeviceService* service);

QString l1DeviceIdForSerial(bentchtop::device::services::IDeviceService* service, const QString& serial);

bool removeEcDeviceViaL1(bentchtop::device::services::IDeviceService* service, const QString& serial);

QString activatedDeviceSerialFromL1(bentchtop::device::services::IDeviceService* service);
bool setEcActiveDeviceViaL1(bentchtop::device::services::IDeviceService* service, const QString& serial);

} // namespace ec_host::device

#endif
