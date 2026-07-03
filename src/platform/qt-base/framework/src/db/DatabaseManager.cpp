#include "DatabaseManager.h"
#include "db/DatabaseBackendFactory.h"
#include "db/DatabaseConnectionConfig.h"
#include "db/backends/IDatabaseBackend.h"
#include "db/backends/SqliteDatabaseBackend.h"
#include "db/SettingsSchema.h"
#include "LoggerDll.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonValue>
#include <QDateTime>
#include <QDir>
#include <QUuid>
#include <QJsonDocument>
#include <QCoreApplication>
#include <QFile>

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "system_settings/ISystemSettingsService.h"
#include "instrument_control/IInstrumentControlService.h"
#include "bentchtop/EcHostDeviceBridge.h"
#endif

namespace {

bool sqliteTableExists(const QSqlDatabase& db, const QString& tableName)
{
    if (!db.isValid() || !db.isOpen() || tableName.trimmed().isEmpty())
        return false;
    QSqlQuery q(db);
    q.prepare(QStringLiteral("SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1"));
    q.addBindValue(tableName.trimmed());
    if (!q.exec())
        return false;
    return q.next();
}

QString deriveEcDeviceModel(const QString &serial, const QString &hardwareVer)
{
    const QString hw = hardwareVer.trimmed();
    if (!hw.isEmpty() && hw != QLatin1String("1.0"))
        return hw;

    const QStringList parts = serial.split(QLatin1Char('-'));
    if (parts.size() >= 2)
        return parts[0] + QLatin1Char('-') + parts[1];
    if (!parts.isEmpty())
        return parts[0];
    return QString();
}

QVariantMap buildEcManagementDeviceRow(const QString &name,
                                       const QString &serial,
                                       const QString &hardwareVer,
                                       int channelCount,
                                       const QString &fullVersion,
                                       const QString &lastConnect,
                                       int activeChannels,
                                       const QString &status,
                                       const QString &ipAddress)
{
    QVariantMap row;
    row.insert(QStringLiteral("id"), serial);
    row.insert(QStringLiteral("name"), name.trimmed().isEmpty() ? QStringLiteral("-") : name.trimmed());

    const QString model = deriveEcDeviceModel(serial, hardwareVer);
    row.insert(QStringLiteral("model"), model.isEmpty() ? QStringLiteral("-") : model);
    row.insert(QStringLiteral("status"), status);
    row.insert(QStringLiteral("ip"), ipAddress.trimmed().isEmpty() ? QStringLiteral("-") : ipAddress.trimmed());
    row.insert(QStringLiteral("connection"), QStringLiteral("network"));
    row.insert(QStringLiteral("channels"), channelCount);
    row.insert(QStringLiteral("activeChannels"), activeChannels);

    QString firmware = fullVersion.trimmed();
    if (firmware.isEmpty())
        firmware = model;
    row.insert(QStringLiteral("firmware"), firmware.isEmpty() ? QStringLiteral("-") : firmware);
    row.insert(QStringLiteral("lastConnect"), lastConnect.trimmed().isEmpty() ? QStringLiteral("-") : lastConnect.trimmed());

    const bool isVirtual = serial.startsWith(QLatin1String("VIRT"), Qt::CaseInsensitive)
        || name.contains(QStringLiteral("虚拟"));
    row.insert(QStringLiteral("isVirtual"), isVirtual);
    return row;
}

void appendEcManagementDevicesFromDatabase(const QSqlDatabase &db,
                                           const QString &ipAddress,
                                           QVariantList *out)
{
    if (!out || !db.isValid() || !db.isOpen() || db.driverName() != QLatin1String("QSQLITE"))
        return;
    if (!sqliteTableExists(db, QStringLiteral("ec_device_info")))
        return;

    QSqlQuery q(db);
    if (!q.exec(QStringLiteral(
            "SELECT d.device_name, d.serial_number, COALESCE(d.hardware_ver, ''), "
            "COALESCE(d.channel_count, 0), COALESCE(d.full_version, ''), "
            "COALESCE(d.gmt_modified, d.gmt_created, ''), "
            "COALESCE(SUM(CASE WHEN c.is_deleted = 0 AND c.channel_status > 0 THEN 1 ELSE 0 END), 0), "
            "CASE "
            "  WHEN datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) "
            "       >= datetime('now', 'localtime', '-15 minutes') "
            "  THEN 'online' ELSE 'offline' "
            "END "
            "FROM ec_device_info d "
            "LEFT JOIN ec_device_channel c ON c.device_id = d.id "
            "WHERE COALESCE(d.is_deleted, 0) = 0 "
            "GROUP BY d.id, d.device_name, d.serial_number, d.hardware_ver, d.channel_count, "
            "         d.full_version, d.gmt_modified, d.gmt_created "
            "ORDER BY datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) DESC"))) {
        Logger_WarnM("system", "DatabaseManager", "queryEcManagementDevices failed: %s",
                     qPrintable(q.lastError().text()));
        return;
    }

    while (q.next()) {
        out->append(buildEcManagementDeviceRow(
            q.value(0).toString(),
            q.value(1).toString(),
            q.value(2).toString(),
            q.value(3).toInt(),
            q.value(4).toString(),
            q.value(5).toString(),
            q.value(6).toInt(),
            q.value(7).toString(),
            ipAddress));
    }
}

bool softDeleteEcDeviceInDatabase(QSqlDatabase &db, const QString &serialNumber)
{
    const QString serial = serialNumber.trimmed();
    if (serial.isEmpty() || !db.isValid() || !db.isOpen())
        return false;

    QSqlQuery lookup(db);
    lookup.prepare(QStringLiteral(
        "SELECT id FROM ec_device_info WHERE serial_number = ? AND COALESCE(is_deleted, 0) = 0"));
    lookup.addBindValue(serial);
    if (!lookup.exec()) {
        Logger_WarnM("system", "DatabaseManager", "deleteEcDevice lookup failed: %s",
                     qPrintable(lookup.lastError().text()));
        return false;
    }
    if (!lookup.next())
        return true;

    const int deviceId = lookup.value(0).toInt();
    if (!db.transaction())
        return false;

    QSqlQuery channelUpdate(db);
    channelUpdate.prepare(QStringLiteral(
        "UPDATE ec_device_channel SET is_deleted = 1 "
        "WHERE device_id = ? AND COALESCE(is_deleted, 0) = 0"));
    channelUpdate.addBindValue(deviceId);
    if (!channelUpdate.exec()) {
        db.rollback();
        return false;
    }

    QSqlQuery deviceUpdate(db);
    deviceUpdate.prepare(QStringLiteral(
        "UPDATE ec_device_info SET is_deleted = 1, gmt_modified = datetime('now','localtime') "
        "WHERE id = ? AND COALESCE(is_deleted, 0) = 0"));
    deviceUpdate.addBindValue(deviceId);
    if (!deviceUpdate.exec()) {
        db.rollback();
        return false;
    }

    return db.commit();
}

QVariantList buildMockEcOnlineDevicesForAddDialog(int scanGeneration)
{
    QVariantList devices;

    const auto appendRow = [&](const QString &comm,
                               const QString &device,
                               const QString &address,
                               const QString &serialNumber) {
        QVariantMap row;
        row.insert(QStringLiteral("comm"), comm);
        row.insert(QStringLiteral("device"), device);
        row.insert(QStringLiteral("address"), address);
        row.insert(QStringLiteral("serialNumber"), serialNumber);
        devices.append(row);
    };

    appendRow(QStringLiteral("COM3"), QStringLiteral("DJS-660E"),
              QStringLiteral("192.168.1.105"), QStringLiteral("SN20260430001"));
    appendRow(QStringLiteral("COM5"), QStringLiteral("DJS-630"),
              QStringLiteral("192.168.1.106"), QStringLiteral("SN20260428002"));

    if (scanGeneration % 2 == 1) {
        appendRow(QStringLiteral("NET"), QStringLiteral("DJS-660"),
                  QStringLiteral("192.168.1.107"), QStringLiteral("SN20260430003"));
    }

    return devices;
}

}

DatabaseManager::DatabaseManager(QObject* parent)
    : QObject(parent)
{
}

DatabaseManager::~DatabaseManager()
{
    closeDatabase();
}

QSqlDatabase DatabaseManager::sqlDatabase() const
{
    if (!m_backend || !m_backend->isOpen())
        return QSqlDatabase();
    return m_backend->database();
}

bool DatabaseManager::isDatabaseOpen() const
{
    const QSqlDatabase db = sqlDatabase();
    return db.isValid() && db.isOpen();
}

bool DatabaseManager::openDatabase(const QString& filePath)
{
    closeDatabase();
    m_backend = createDatabaseBackend(DatabaseKind::Sqlite);
    const DatabaseConnectionConfig cfg = DatabaseConnectionConfig::fromSqlite(filePath);
    if (!m_backend->open(cfg)) {
        QString err = m_backend->lastErrorText();
        if (err.isEmpty()) {
            const QSqlDatabase d = m_backend->database();
            if (d.isValid())
                err = d.lastError().text();
        }
        Logger_ErrorM("system", "DatabaseManager", "Failed to open database: %s", qPrintable(err));
        emit errorOccurred(err);
        m_backend.reset();
        return false;
    }
    return true;
}

bool DatabaseManager::connectDatabase(int kind, const QVariantMap& options)
{
    const auto k = static_cast<DatabaseKind>(kind);
    if (k != DatabaseKind::Sqlite && k != DatabaseKind::MySql && k != DatabaseKind::PostgreSql) {
        emit errorOccurred(QStringLiteral("Invalid database kind"));
        return false;
    }
    closeDatabase();
    m_backend = createDatabaseBackend(k);
    if (!m_backend) {
        if (k == DatabaseKind::MySql || k == DatabaseKind::PostgreSql) {
            emit errorOccurred(
                QStringLiteral("MySQL/PostgreSQL 尚未提供内置后端；请实现 IDatabaseBackend 并在 DatabaseBackendFactory 中注册，或暂用 SQLite。"));
        } else {
            emit errorOccurred(QStringLiteral("Unsupported database kind"));
        }
        return false;
    }
    DatabaseConnectionConfig cfg = DatabaseConnectionConfig::fromVariantMap(k, options);
    if (k == DatabaseKind::Sqlite && cfg.sqliteFilePath.isEmpty() && options.contains(QStringLiteral("sqliteFilePath")))
        cfg.sqliteFilePath = options.value(QStringLiteral("sqliteFilePath")).toString();
    if (!m_backend->open(cfg)) {
        QString err = m_backend->lastErrorText();
        if (err.isEmpty()) {
            const QSqlDatabase d = m_backend->database();
            if (d.isValid())
                err = d.lastError().text();
        }
        emit errorOccurred(err);
        m_backend.reset();
        return false;
    }
    return true;
}

void DatabaseManager::closeDatabase()
{
    m_backend.reset();
}

bool DatabaseManager::initSchema()
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }

    const QSqlDatabase db = sqlDatabase();
    if (db.driverName() != QLatin1String("QSQLITE")) {
        const QString msg = QStringLiteral(
                                  "initSchema() 内建 DDL 仅适用于 SQLite；当前驱动为 \"%1\"。请使用 SQLite 或自行在服务器执行等效迁移。")
                              .arg(db.driverName());
        Logger_WarnM("system", "DatabaseManager", "%s", qPrintable(msg));
        emit errorOccurred(msg);
        return false;
    }

    QSqlQuery q(db);

    if (!q.exec("CREATE TABLE IF NOT EXISTS schema_info (key TEXT PRIMARY KEY, value TEXT)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create schema_info: %s", qPrintable(q.lastError().text()));
        return false;
    }

    if (!initSettingsSchema(db)) {
        return false;
    }

    Logger_InfoM("system", "DatabaseManager", "Database schema initialized");
    return true;
}

QJsonArray DatabaseManager::queryEcHomeDevices(int limit) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Device())
        return ec_host::device::ecHomeDevicesFromL1(m_instrumentControl->deviceService(), limit);
    emitStrictL1Unavailable(QStringLiteral("Device"));
    return {};
#else
    QJsonArray out;
    if (!isDatabaseOpen())
        return out;

    const QSqlDatabase db = sqlDatabase();
    if (db.driverName() != QLatin1String("QSQLITE"))
        return out;
    if (!sqliteTableExists(db, QStringLiteral("ec_device_info")))
        return out;

    QSqlQuery q(db);
    q.prepare(
        "SELECT d.id, d.device_name, d.serial_number, d.hardware_ver, "
        "COALESCE(d.channel_count, 0), "
        "COALESCE(SUM(CASE WHEN c.is_deleted = 0 AND c.channel_status > 0 THEN 1 ELSE 0 END), 0) AS active_channels, "
        "COALESCE(d.gmt_modified, d.gmt_created, ''), "
        "CASE "
        "  WHEN datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) >= datetime('now', 'localtime', '-15 minutes') "
        "  THEN 'online' ELSE 'offline' "
        "END AS device_status "
        "FROM ec_device_info d "
        "LEFT JOIN ec_device_channel c ON c.device_id = d.id "
        "WHERE COALESCE(d.is_deleted, 0) = 0 "
        "GROUP BY d.id, d.device_name, d.serial_number, d.hardware_ver, d.channel_count, d.gmt_modified, d.gmt_created "
        "ORDER BY datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) DESC "
        "LIMIT ?");
    q.addBindValue(limit > 0 ? limit : 1);
    if (!q.exec()) {
        Logger_WarnM("system", "DatabaseManager", "queryEcHomeDevices failed: %s", qPrintable(q.lastError().text()));
        return out;
    }

    while (q.next()) {
        QJsonObject obj;
        obj.insert(QStringLiteral("device_id"), q.value(0).toInt());
        obj.insert(QStringLiteral("device_name"), q.value(1).toString());
        obj.insert(QStringLiteral("serial_number"), q.value(2).toString());
        obj.insert(QStringLiteral("hardware_ver"), q.value(3).toString());
        obj.insert(QStringLiteral("channel_count"), q.value(4).toInt());
        obj.insert(QStringLiteral("active_channels"), q.value(5).toInt());
        obj.insert(QStringLiteral("updated_at"), q.value(6).toString());
        obj.insert(QStringLiteral("status"), q.value(7).toString());
        out.append(obj);
    }
    return out;
#endif
}

QVariantMap DatabaseManager::queryEcActiveDevice() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Device()) {
        const QString activeSerial = getSetting(QStringLiteral("ec/active_device_serial")).trimmed();
        QVariantMap l1Row =
            ec_host::device::ecActiveDeviceFromL1(m_instrumentControl->deviceService(), activeSerial);
        if (l1Row.value(QStringLiteral("visible")).toBool()) {
            const QString commIp = getSetting(QStringLiteral("instrument_comm.ip_address")).trimmed();
            QString firmware = l1Row.value(QStringLiteral("full_version")).toString().trimmed();
            if (firmware.isEmpty())
                firmware = l1Row.value(QStringLiteral("hardware_ver")).toString().trimmed();
            if (firmware.isEmpty())
                firmware = QStringLiteral("-");
            l1Row.insert(QStringLiteral("firmware_version"), firmware);
            l1Row.insert(QStringLiteral("ip_address"), commIp.isEmpty() ? QStringLiteral("-") : commIp);
            l1Row.insert(QStringLiteral("status_label"), QStringLiteral("在线"));
            return l1Row;
        }
        return l1Row;
    }
    emitStrictL1Unavailable(QStringLiteral("Device"));
    QVariantMap unavailable;
    unavailable.insert(QStringLiteral("visible"), false);
    return unavailable;
#else
    QVariantMap out;
    out.insert(QStringLiteral("visible"), false);
    if (!isDatabaseOpen())
        return out;

    const QSqlDatabase db = sqlDatabase();
    if (db.driverName() != QLatin1String("QSQLITE"))
        return out;
    if (!sqliteTableExists(db, QStringLiteral("ec_device_info")))
        return out;

    const auto queryOnlineDevice = [&](const QString &serialFilter) -> QVariantMap {
        QSqlQuery q(db);
        QString sql = QStringLiteral(
            "SELECT d.device_name, d.serial_number, d.hardware_ver, d.full_version, "
            "CASE "
            "  WHEN datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) "
            "       >= datetime('now', 'localtime', '-15 minutes') "
            "  THEN 'online' ELSE 'offline' "
            "END AS device_status "
            "FROM ec_device_info d "
            "WHERE COALESCE(d.is_deleted, 0) = 0 "
            "  AND datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) "
            "      >= datetime('now', 'localtime', '-15 minutes') ");
        if (!serialFilter.isEmpty())
            sql += QStringLiteral("AND d.serial_number = ? ");
        sql += QStringLiteral(
            "ORDER BY datetime(COALESCE(d.gmt_modified, d.gmt_created, '1970-01-01 00:00:00')) DESC "
            "LIMIT 1");

        if (!serialFilter.isEmpty()) {
            q.prepare(sql);
            q.addBindValue(serialFilter);
        } else if (!q.prepare(sql)) {
            return {};
        }

        if (!q.exec()) {
            Logger_WarnM("system", "DatabaseManager", "queryEcActiveDevice failed: %s",
                         qPrintable(q.lastError().text()));
            return {};
        }
        if (!q.next())
            return {};

        QVariantMap row;
        row.insert(QStringLiteral("device_name"), q.value(0).toString());
        row.insert(QStringLiteral("serial_number"), q.value(1).toString());
        row.insert(QStringLiteral("hardware_ver"), q.value(2).toString());
        row.insert(QStringLiteral("full_version"), q.value(3).toString());
        row.insert(QStringLiteral("status"), q.value(4).toString());
        return row;
    };

    const QString activeSerial = getSetting(QStringLiteral("ec/active_device_serial")).trimmed();
    QVariantMap device = activeSerial.isEmpty() ? QVariantMap() : queryOnlineDevice(activeSerial);
    if (device.isEmpty())
        device = queryOnlineDevice(QString());

    if (device.isEmpty() || device.value(QStringLiteral("status")).toString() != QStringLiteral("online"))
        return out;

    QString firmware = device.value(QStringLiteral("full_version")).toString().trimmed();
    if (firmware.isEmpty())
        firmware = device.value(QStringLiteral("hardware_ver")).toString().trimmed();
    if (firmware.isEmpty())
        firmware = QStringLiteral("-");

    const QString commIp = getSetting(QStringLiteral("instrument_comm.ip_address")).trimmed();

    out.insert(QStringLiteral("visible"), true);
    out.insert(QStringLiteral("device_name"), device.value(QStringLiteral("device_name")));
    out.insert(QStringLiteral("serial_number"), device.value(QStringLiteral("serial_number")));
    out.insert(QStringLiteral("hardware_ver"), device.value(QStringLiteral("hardware_ver")));
    out.insert(QStringLiteral("firmware_version"), firmware);
    out.insert(QStringLiteral("ip_address"), commIp.isEmpty() ? QStringLiteral("-") : commIp);
    out.insert(QStringLiteral("status"), QStringLiteral("online"));
    out.insert(QStringLiteral("status_label"), QStringLiteral("在线"));
    return out;
#endif
}

QVariantList DatabaseManager::queryEcManagementDevices() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Device()) {
        const QString ipAddress = getSetting(QStringLiteral("instrument_comm.ip_address")).trimmed();
        return ec_host::device::ecManagementDevicesFromL1(m_instrumentControl->deviceService(), ipAddress);
    }
    emitStrictL1Unavailable(QStringLiteral("Device"));
    return {};
#else
    QVariantList out;
    const QString ipAddress = getSetting(QStringLiteral("instrument_comm.ip_address")).trimmed();

    const QString equipmentDbPath = QDir(QCoreApplication::applicationDirPath())
                                        .filePath(QStringLiteral("db/equipment_connection.db"));
    if (QFile::exists(equipmentDbPath)) {
        const QString connName = QStringLiteral("ec_mgmt_devices_%1")
                                     .arg(QUuid::createUuid().toString(QUuid::Id128));
        if (QSqlDatabase::contains(connName))
            QSqlDatabase::removeDatabase(connName);

        QSqlDatabase ecDb = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connName);
        ecDb.setDatabaseName(equipmentDbPath);
        if (ecDb.open()) {
            appendEcManagementDevicesFromDatabase(ecDb, ipAddress, &out);
            ecDb.close();
        }
        ecDb = QSqlDatabase();
        QSqlDatabase::removeDatabase(connName);
    }

    if (out.isEmpty() && isDatabaseOpen())
        appendEcManagementDevicesFromDatabase(sqlDatabase(), ipAddress, &out);

    return out;
#endif
}

bool DatabaseManager::deleteEcDevice(const QString &deviceSerial)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Device())
        return ec_host::device::removeEcDeviceViaL1(m_instrumentControl->deviceService(), deviceSerial);
    emitStrictL1Unavailable(QStringLiteral("Device"));
    return false;
#else
    const QString serial = deviceSerial.trimmed();
    if (serial.isEmpty())
        return false;

    bool attempted = false;
    bool ok = true;

    if (isDatabaseOpen()) {
        attempted = true;
        QSqlDatabase db = sqlDatabase();
        if (!softDeleteEcDeviceInDatabase(db, serial))
            ok = false;
    }

    const QString dbPath = QDir(QCoreApplication::applicationDirPath())
                               .filePath(QStringLiteral("db/equipment_connection.db"));
    if (QFile::exists(dbPath)) {
        const QString connName = QStringLiteral("ec_mgmt_delete_%1")
                                     .arg(QUuid::createUuid().toString(QUuid::Id128));
        if (QSqlDatabase::contains(connName))
            QSqlDatabase::removeDatabase(connName);

        QSqlDatabase ecDb = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connName);
        ecDb.setDatabaseName(dbPath);
        if (ecDb.open()) {
            attempted = true;
            if (!softDeleteEcDeviceInDatabase(ecDb, serial))
                ok = false;
            ecDb.close();
        }
        ecDb = QSqlDatabase();
        QSqlDatabase::removeDatabase(connName);
    }

    return attempted && ok;
#endif
}

bool DatabaseManager::setEcActiveDeviceSerial(const QString &deviceSerial)
{
    return setSetting(QStringLiteral("ec/active_device_serial"), deviceSerial.trimmed());
}

QVariantMap DatabaseManager::scanEcOnlineDevicesForAddDialog()
{
    QVariantMap out;
    out.insert(QStringLiteral("accepted"), false);
    out.insert(QStringLiteral("busy"), false);
    out.insert(QStringLiteral("devices"), QVariantList());

    bool expected = false;
    if (!m_ecOnlineDeviceScanBusy.compare_exchange_strong(expected, true)) {
        out.insert(QStringLiteral("busy"), true);
        return out;
    }

    struct BusyGuard {
        std::atomic<bool> &flag;
        ~BusyGuard() { flag.store(false); }
    } guard { m_ecOnlineDeviceScanBusy };

    static int s_scanGeneration = 0;
    ++s_scanGeneration;

    out.insert(QStringLiteral("accepted"), true);
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Device()) {
        out.insert(QStringLiteral("devices"),
            ec_host::device::ecOnlineScanResultsFromL1(m_instrumentControl->deviceService()));
        return out;
    }
    emitStrictL1Unavailable(QStringLiteral("Device"));
    out.insert(QStringLiteral("accepted"), false);
    out.insert(QStringLiteral("error"), QStringLiteral("L1 设备服务未就绪"));
    return out;
#else
    out.insert(QStringLiteral("devices"), buildMockEcOnlineDevicesForAddDialog(s_scanGeneration));
    return out;
#endif
}

void DatabaseManager::setSystemSettingsService(bentchtop::modules::system_settings::ISystemSettingsService* service)
{
    m_systemSettings = service;
}

void DatabaseManager::setInstrumentControlService(
    bentchtop::modules::instrument_control::IInstrumentControlService* service)
{
    m_instrumentControl = service;
}

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
void DatabaseManager::emitStrictL1Unavailable(const QString& serviceName) const
{
    const_cast<DatabaseManager*>(this)->errorOccurred(
        QStringLiteral("Bentchtop L1 %1 不可用，已禁止 SQLite 业务回退").arg(serviceName));
}
#endif

bool DatabaseManager::useL1Settings() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_systemSettings != nullptr && m_systemSettings->isReady();
#else
    return false;
#endif
}

bool DatabaseManager::useL1Device() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_instrumentControl && m_instrumentControl->isReady()
        && ec_host::device::isL1DeviceServiceReady(m_instrumentControl->deviceService());
#else
    return false;
#endif
}
