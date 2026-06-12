#include "EcDeviceManagementStore.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtCore/QSettings>
#include <QtCore/QVariantMap>
#include <QtSql/QSqlDatabase>
#include <QtSql/QSqlError>
#include <QtSql/QSqlQuery>

namespace Ms {

namespace {

constexpr auto kSettingsOrg = "INESA";
constexpr auto kSettingsApp = "EcHost";
constexpr auto kActiveDeviceKey = "deviceManagement/activeDeviceId";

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

} // namespace

EcDeviceManagementStore::EcDeviceManagementStore(QObject *parent)
    : QObject(parent)
{
    m_connectionName = QStringLiteral("ec_device_management_store");
    loadActiveDeviceId();
    ensureDatabase();
}

EcDeviceManagementStore *EcDeviceManagementStore::create(QQmlEngine *engine, QJSEngine *scriptEngine)
{
    Q_UNUSED(engine)
    Q_UNUSED(scriptEngine)
    return new EcDeviceManagementStore();
}

void EcDeviceManagementStore::loadActiveDeviceId()
{
    QSettings settings(kSettingsOrg, kSettingsApp);
    m_activeDeviceId = settings.value(QString::fromLatin1(kActiveDeviceKey)).toString();
}

void EcDeviceManagementStore::persistActiveDeviceId()
{
    QSettings settings(kSettingsOrg, kSettingsApp);
    settings.setValue(QString::fromLatin1(kActiveDeviceKey), m_activeDeviceId);
}

void EcDeviceManagementStore::setActiveDeviceId(const QString &deviceId)
{
    const QString normalized = deviceId.trimmed();
    if (m_activeDeviceId == normalized)
        return;
    m_activeDeviceId = normalized;
    persistActiveDeviceId();
    emit activeDeviceIdChanged();
}

bool EcDeviceManagementStore::openDatabase()
{
    if (m_databaseReady)
        return true;

    const QString dbDir = QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("db"));
    QDir dir;
    if (!dir.exists(dbDir) && !dir.mkpath(dbDir))
        return false;

    const QString dbPath = QDir(dbDir).absoluteFilePath(QStringLiteral("equipment_connection.db"));
    if (QSqlDatabase::contains(m_connectionName))
        QSqlDatabase::removeDatabase(m_connectionName);

    QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), m_connectionName);
    db.setDatabaseName(dbPath);
    if (!db.open())
        return false;

    QSqlQuery pragma(db);
    pragma.exec(QStringLiteral("PRAGMA foreign_keys = ON;"));
    m_databaseReady = true;
    emit databaseReadyChanged();
    return true;
}

bool EcDeviceManagementStore::ensureDatabase()
{
    return openDatabase();
}

bool EcDeviceManagementStore::deleteDevice(const QString &serialNumber)
{
    const QString serial = serialNumber.trimmed();
    if (serial.isEmpty())
        return false;

    if (!openDatabase())
        return false;

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    if (!db.isOpen())
        return false;

    QSqlQuery lookup(db);
    lookup.prepare(QStringLiteral(
        "SELECT id FROM ec_device_info WHERE serial_number = :serial AND is_deleted = 0"));
    lookup.bindValue(QStringLiteral(":serial"), serial);
    if (!lookup.exec()) {
        qWarning() << "[EcDeviceManagementStore] lookup failed:" << lookup.lastError().text();
        return false;
    }
    if (!lookup.next())
        return true;

    const int deviceId = lookup.value(0).toInt();
    if (!db.transaction()) {
        qWarning() << "[EcDeviceManagementStore] begin transaction failed:" << db.lastError().text();
        return false;
    }

    QSqlQuery channelUpdate(db);
    channelUpdate.prepare(QStringLiteral(
        "UPDATE ec_device_channel SET is_deleted = 1 "
        "WHERE device_id = :device_id AND is_deleted = 0"));
    channelUpdate.bindValue(QStringLiteral(":device_id"), deviceId);
    if (!channelUpdate.exec()) {
        db.rollback();
        qWarning() << "[EcDeviceManagementStore] channel delete failed:" << channelUpdate.lastError().text();
        return false;
    }

    QSqlQuery deviceUpdate(db);
    deviceUpdate.prepare(QStringLiteral(
        "UPDATE ec_device_info SET is_deleted = 1, gmt_modified = datetime('now','localtime') "
        "WHERE id = :device_id AND is_deleted = 0"));
    deviceUpdate.bindValue(QStringLiteral(":device_id"), deviceId);
    if (!deviceUpdate.exec()) {
        db.rollback();
        qWarning() << "[EcDeviceManagementStore] device delete failed:" << deviceUpdate.lastError().text();
        return false;
    }

    if (!db.commit()) {
        qWarning() << "[EcDeviceManagementStore] commit failed:" << db.lastError().text();
        return false;
    }

    if (m_activeDeviceId == serial)
        setActiveDeviceId(QString());
    return true;
}

QVariantList EcDeviceManagementStore::loadDevicesFromDatabase()
{
    QVariantList rows;
    if (!openDatabase())
        return rows;

    QSqlQuery query(QSqlDatabase::database(m_connectionName));
    if (!query.exec(QStringLiteral(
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
        qWarning() << "[EcDeviceManagementStore] load devices failed:" << query.lastError().text();
        return rows;
    }

    while (query.next()) {
        const QString name = query.value(0).toString();
        const QString serial = query.value(1).toString();
        const QString hardwareVer = query.value(2).toString();
        const int channelCount = query.value(3).toInt();
        const QString fullVersion = query.value(4).toString();
        const QString lastConnect = query.value(5).toString();
        const int activeChannels = query.value(6).toInt();
        const QString status = query.value(7).toString();
        const QString model = deriveEcDeviceModel(serial, hardwareVer);

        QVariantMap row;
        row.insert(QStringLiteral("id"), serial);
        row.insert(QStringLiteral("name"), name.trimmed().isEmpty() ? QStringLiteral("-") : name.trimmed());
        row.insert(QStringLiteral("model"), model.isEmpty() ? QStringLiteral("-") : model);
        row.insert(QStringLiteral("status"), status);
        row.insert(QStringLiteral("ip"), QStringLiteral("-"));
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
        rows.append(row);
    }
    return rows;
}

QVariantMap EcDeviceManagementStore::queryExperimentStatistics(const QString &deviceSerial)
{
    QVariantMap out;
    out.insert(QStringLiteral("visible"), false);

    const QString serial = deviceSerial.trimmed();
    if (serial.isEmpty())
        return out;

    quint32 seed = 0;
    for (const QChar ch : serial)
        seed = seed * 31u + static_cast<quint32>(ch.unicode());

    const auto pick = [&](int base, int spread) -> int {
        return base + static_cast<int>(seed % static_cast<quint32>(spread + 1));
    };

    const int today = pick(3, 12);
    const int week = pick(28, 40);
    const int month = pick(120, 120);
    const int total = pick(900, 800);
    const double successRate = 96.0 + static_cast<double>(seed % 40) / 10.0;
    const int runtimeHours = pick(1500, 1200);

    out.insert(QStringLiteral("visible"), true);
    out.insert(QStringLiteral("device_serial"), serial);
    out.insert(QStringLiteral("today_experiments"), today);
    out.insert(QStringLiteral("week_experiments"), week);
    out.insert(QStringLiteral("month_experiments"), month);
    out.insert(QStringLiteral("total_experiments"), total);
    out.insert(QStringLiteral("success_rate"), successRate);
    out.insert(QStringLiteral("total_runtime_hours"), runtimeHours);
    return out;
}

namespace {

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

} // namespace

QVariantMap EcDeviceManagementStore::scanOnlineDevicesForAddDialog()
{
    QVariantMap out;
    out.insert(QStringLiteral("accepted"), false);
    out.insert(QStringLiteral("busy"), false);
    out.insert(QStringLiteral("devices"), QVariantList());

    bool expected = false;
    if (!m_onlineDeviceScanBusy.compare_exchange_strong(expected, true)) {
        out.insert(QStringLiteral("busy"), true);
        return out;
    }

    struct BusyGuard {
        std::atomic<bool> &flag;
        ~BusyGuard() { flag.store(false); }
    } guard { m_onlineDeviceScanBusy };

    static int s_scanGeneration = 0;
    ++s_scanGeneration;

    out.insert(QStringLiteral("accepted"), true);
    out.insert(QStringLiteral("devices"), buildMockEcOnlineDevicesForAddDialog(s_scanGeneration));
    return out;
}

} // namespace Ms
