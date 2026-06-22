#include "EcDeviceManagementStore.h"

#include "db/DatabaseManager.h"

#include <QQmlContext>
#include <QQmlEngine>

namespace Ms {

EcDeviceManagementStore::EcDeviceManagementStore(QObject *parent)
    : QObject(parent)
{
}

EcDeviceManagementStore *EcDeviceManagementStore::create(QQmlEngine *engine, QJSEngine *scriptEngine)
{
    Q_UNUSED(scriptEngine)

    auto *store = new EcDeviceManagementStore();
    if (engine) {
        QObject *contextObject =
            engine->rootContext()->contextProperty(QStringLiteral("databaseManager")).value<QObject *>();
        store->bindDatabaseManager(qobject_cast<DatabaseManager *>(contextObject));
    }
    return store;
}

void EcDeviceManagementStore::bindDatabaseManager(DatabaseManager *databaseManager)
{
    if (m_databaseManager == databaseManager)
        return;

    m_databaseManager = databaseManager;
    updateDatabaseReady();
    refreshActiveDeviceIdFromBackend();
}

void EcDeviceManagementStore::updateDatabaseReady()
{
    const bool ready = m_databaseManager != nullptr;
    if (m_databaseReady == ready)
        return;
    m_databaseReady = ready;
    emit databaseReadyChanged();
}

void EcDeviceManagementStore::refreshActiveDeviceIdFromBackend()
{
    if (!m_databaseManager)
        return;

    const QString serial = m_databaseManager->getSetting(QStringLiteral("ec/active_device_serial")).trimmed();
    if (m_activeDeviceId == serial)
        return;
    m_activeDeviceId = serial;
    emit activeDeviceIdChanged();
}

void EcDeviceManagementStore::setActiveDeviceId(const QString &deviceId)
{
    const QString normalized = deviceId.trimmed();
    if (m_activeDeviceId == normalized)
        return;

    m_activeDeviceId = normalized;
    if (m_databaseManager)
        m_databaseManager->setEcActiveDeviceSerial(normalized);
    emit activeDeviceIdChanged();
}

bool EcDeviceManagementStore::ensureDatabase()
{
    updateDatabaseReady();
    return m_databaseReady;
}

bool EcDeviceManagementStore::deleteDevice(const QString &serialNumber)
{
    if (!m_databaseManager)
        return false;

    const QString serial = serialNumber.trimmed();
    if (serial.isEmpty())
        return false;

    const bool ok = m_databaseManager->deleteEcDevice(serial);
    if (ok && m_activeDeviceId == serial)
        setActiveDeviceId(QString());
    return ok;
}

QVariantList EcDeviceManagementStore::loadDevicesFromDatabase()
{
    if (!m_databaseManager)
        return {};

    return m_databaseManager->queryEcManagementDevices();
}

QVariantMap EcDeviceManagementStore::scanOnlineDevicesForAddDialog()
{
    if (!m_databaseManager) {
        QVariantMap out;
        out.insert(QStringLiteral("accepted"), false);
        out.insert(QStringLiteral("busy"), false);
        out.insert(QStringLiteral("devices"), QVariantList());
        return out;
    }

    return m_databaseManager->scanEcOnlineDevicesForAddDialog();
}

} // namespace Ms
