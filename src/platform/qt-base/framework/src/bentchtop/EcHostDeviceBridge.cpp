#include "EcHostDeviceBridge.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES

#include "services/IDeviceService.h"

namespace ec_host::device {

namespace {

QString deriveEcDeviceModel(const QString& serial, const QString& hardwareVer)
{
    const QString hw = hardwareVer.trimmed();
    if (!hw.isEmpty() && hw != QStringLiteral("1.0"))
        return hw;

    const QStringList parts = serial.split(QLatin1Char('-'));
    if (parts.size() >= 2)
        return parts[0] + QLatin1Char('-') + parts[1];
    if (!parts.isEmpty())
        return parts[0];
    return QString();
}

QString normalizedStatus(const QJsonObject& device)
{
    const QString status = device.value(QStringLiteral("status")).toString().trimmed().toLower();
    if (status == QStringLiteral("online") || device.value(QStringLiteral("connected")).toBool())
        return QStringLiteral("online");
    return QStringLiteral("offline");
}

QString deviceSerial(const QJsonObject& device)
{
    const QString serial = device.value(QStringLiteral("serialNumber")).toString().trimmed();
    if (!serial.isEmpty())
        return serial;
    return device.value(QStringLiteral("id")).toString().trimmed();
}

QString commLabelForDevice(const QJsonObject& device)
{
    const QString connectionType = device.value(QStringLiteral("connectionType")).toString().trimmed().toLower();
    if (connectionType.contains(QStringLiteral("serial")) || connectionType.contains(QStringLiteral("com")))
        return QStringLiteral("COM");
    return QStringLiteral("NET");
}

} // namespace

bool isL1DeviceServiceReady(bentchtop::device::services::IDeviceService* service)
{
    return service && service->isAvailable();
}

QVariantMap l1DeviceToEcManagementRow(const QJsonObject& device, const QString& fallbackIp)
{
    const QString serial = deviceSerial(device);
    const QString name = device.value(QStringLiteral("name")).toString();
    const QString model = device.value(QStringLiteral("model")).toString();
    const QString firmware = device.value(QStringLiteral("firmwareVersion")).toString();
    const QString status = normalizedStatus(device);
    QString ip = device.value(QStringLiteral("ipAddress")).toString().trimmed();
    if (ip.isEmpty())
        ip = fallbackIp.trimmed();

    const QString hardwareVer = model.isEmpty() ? firmware : model;
    const int channelCount = device.value(QStringLiteral("channelCount")).toInt(16);
    const int activeChannels = status == QStringLiteral("online") ? qMax(1, channelCount > 0 ? 1 : 0) : 0;

    QVariantMap row;
    row.insert(QStringLiteral("id"), serial.isEmpty() ? device.value(QStringLiteral("id")).toString() : serial);
    row.insert(QStringLiteral("name"), name.trimmed().isEmpty() ? QStringLiteral("-") : name.trimmed());
    const QString derivedModel = deriveEcDeviceModel(serial, hardwareVer);
    row.insert(QStringLiteral("model"), derivedModel.isEmpty() ? QStringLiteral("-") : derivedModel);
    row.insert(QStringLiteral("status"), status);
    row.insert(QStringLiteral("ip"), ip.isEmpty() ? QStringLiteral("-") : ip);
    row.insert(QStringLiteral("connection"), QStringLiteral("network"));
    row.insert(QStringLiteral("channels"), channelCount);
    row.insert(QStringLiteral("activeChannels"), activeChannels);
    row.insert(QStringLiteral("firmware"),
               firmware.trimmed().isEmpty() ? (derivedModel.isEmpty() ? QStringLiteral("-") : derivedModel) : firmware);
    row.insert(QStringLiteral("lastConnect"), device.value(QStringLiteral("lastModified")).toString());
    const bool isVirtual = serial.startsWith(QStringLiteral("VIRT"), Qt::CaseInsensitive)
        || name.contains(QStringLiteral("虚拟"));
    row.insert(QStringLiteral("isVirtual"), isVirtual);
    return row;
}

QJsonObject l1DeviceToEcHomeRow(const QJsonObject& device)
{
    const QString serial = deviceSerial(device);
    const QString model = device.value(QStringLiteral("model")).toString();
    const QString firmware = device.value(QStringLiteral("firmwareVersion")).toString();

    QJsonObject obj;
    obj.insert(QStringLiteral("device_id"), static_cast<qint64>(qHash(device.value(QStringLiteral("id")).toString())));
    obj.insert(QStringLiteral("device_name"), device.value(QStringLiteral("name")).toString());
    obj.insert(QStringLiteral("serial_number"), serial);
    obj.insert(QStringLiteral("hardware_ver"), model.isEmpty() ? firmware : model);
    obj.insert(QStringLiteral("channel_count"), device.value(QStringLiteral("channelCount")).toInt(16));
    obj.insert(QStringLiteral("active_channels"), normalizedStatus(device) == QStringLiteral("online") ? 1 : 0);
    obj.insert(QStringLiteral("updated_at"), device.value(QStringLiteral("lastModified")).toString());
    obj.insert(QStringLiteral("status"), normalizedStatus(device));
    return obj;
}

QVariantMap l1DeviceToEcActiveRow(const QJsonObject& device)
{
    QVariantMap row;
    row.insert(QStringLiteral("device_name"), device.value(QStringLiteral("name")).toString());
    row.insert(QStringLiteral("serial_number"), deviceSerial(device));
    const QString model = device.value(QStringLiteral("model")).toString();
    const QString firmware = device.value(QStringLiteral("firmwareVersion")).toString();
    row.insert(QStringLiteral("hardware_ver"), model);
    row.insert(QStringLiteral("full_version"), firmware.isEmpty() ? model : firmware);
    row.insert(QStringLiteral("status"), normalizedStatus(device));
    return row;
}

QVariantList ecManagementDevicesFromL1(bentchtop::device::services::IDeviceService* service,
                                       const QString& fallbackIp)
{
    QVariantList out;
    if (!isL1DeviceServiceReady(service))
        return out;

    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        out.append(l1DeviceToEcManagementRow(value.toObject(), fallbackIp));
    }
    return out;
}

QJsonArray ecHomeDevicesFromL1(bentchtop::device::services::IDeviceService* service, int limit)
{
    QJsonArray out;
    if (!isL1DeviceServiceReady(service))
        return out;

    int count = 0;
    const int maxRows = limit > 0 ? limit : 8;
    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        out.append(l1DeviceToEcHomeRow(value.toObject()));
        if (++count >= maxRows)
            break;
    }
    return out;
}

QVariantMap ecActiveDeviceFromL1(bentchtop::device::services::IDeviceService* service,
                                 const QString& preferredSerial)
{
    QVariantMap out;
    out.insert(QStringLiteral("visible"), false);
    if (!isL1DeviceServiceReady(service))
        return out;

    QString activeSerial = preferredSerial.trimmed();
    if (activeSerial.isEmpty())
        activeSerial = activatedDeviceSerialFromL1(service);

    const auto pickIfOnline = [&](const QJsonObject& device) -> bool {
        if (normalizedStatus(device) != QStringLiteral("online"))
            return false;
        const QVariantMap row = l1DeviceToEcActiveRow(device);
        out.insert(QStringLiteral("visible"), true);
        out.insert(QStringLiteral("device_name"), row.value(QStringLiteral("device_name")));
        out.insert(QStringLiteral("serial_number"), row.value(QStringLiteral("serial_number")));
        out.insert(QStringLiteral("hardware_ver"), row.value(QStringLiteral("hardware_ver")));
        out.insert(QStringLiteral("full_version"), row.value(QStringLiteral("full_version")));
        out.insert(QStringLiteral("status"), row.value(QStringLiteral("status")));
        return true;
    };

    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        const QJsonObject device = value.toObject();
        if (!activeSerial.isEmpty() && deviceSerial(device) != activeSerial)
            continue;
        if (pickIfOnline(device))
            return out;
    }

    if (!activeSerial.isEmpty()) {
        for (const QJsonValue& value : service->listDevices()) {
            if (value.isObject() && pickIfOnline(value.toObject()))
                return out;
        }
    }
    return out;
}

QVariantList ecOnlineScanResultsFromL1(bentchtop::device::services::IDeviceService* service)
{
    QVariantList devices;
    if (!isL1DeviceServiceReady(service))
        return devices;

    service->refreshDevices();
    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        const QJsonObject device = value.toObject();
        if (normalizedStatus(device) != QStringLiteral("online"))
            continue;

        QVariantMap row;
        row.insert(QStringLiteral("comm"), commLabelForDevice(device));
        row.insert(QStringLiteral("device"),
                   device.value(QStringLiteral("model")).toString().trimmed().isEmpty()
                       ? device.value(QStringLiteral("name")).toString()
                       : device.value(QStringLiteral("model")).toString());
        row.insert(QStringLiteral("address"), device.value(QStringLiteral("ipAddress")).toString());
        row.insert(QStringLiteral("serialNumber"), deviceSerial(device));
        devices.append(row);
    }
    return devices;
}

QString l1DeviceIdForSerial(bentchtop::device::services::IDeviceService* service, const QString& serial)
{
    if (!isL1DeviceServiceReady(service) || serial.trimmed().isEmpty())
        return {};

    const QString target = serial.trimmed();
    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        const QJsonObject device = value.toObject();
        if (deviceSerial(device) == target)
            return device.value(QStringLiteral("id")).toString();
    }
    return {};
}

bool removeEcDeviceViaL1(bentchtop::device::services::IDeviceService* service, const QString& serial)
{
    const QString deviceId = l1DeviceIdForSerial(service, serial);
    if (deviceId.isEmpty())
        return false;
    return service->removeDevices({deviceId});
}

QString activatedDeviceSerialFromL1(bentchtop::device::services::IDeviceService* service)
{
    if (!isL1DeviceServiceReady(service))
        return {};
    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        const QJsonObject device = value.toObject();
        if (device.value(QStringLiteral("isActivated")).toBool())
            return deviceSerial(device);
    }
    return {};
}

bool setEcActiveDeviceViaL1(bentchtop::device::services::IDeviceService* service, const QString& serial)
{
    if (!isL1DeviceServiceReady(service))
        return false;

    const QString target = serial.trimmed();
    QStringList toToggle;
    for (const QJsonValue& value : service->listDevices()) {
        if (!value.isObject())
            continue;
        const QJsonObject device = value.toObject();
        const QString id = device.value(QStringLiteral("id")).toString();
        if (id.isEmpty())
            continue;
        const QString devSerial = deviceSerial(device);
        const bool activated = device.value(QStringLiteral("isActivated")).toBool();
        if (target.isEmpty()) {
            if (activated)
                toToggle.append(id);
        } else if (devSerial == target) {
            if (!activated)
                toToggle.append(id);
        } else if (activated) {
            toToggle.append(id);
        }
    }

    bool ok = true;
    for (const QString& id : toToggle) {
        if (!service->toggleActivation({id}))
            ok = false;
    }
    return ok;
}

} // namespace ec_host::device

#endif
