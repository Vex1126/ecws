#include "db/EcDeviceDatabase.h"

#include "db/DatabaseBackendFactory.h"
#include "db/backends/IDatabaseBackend.h"

#include <QtSql/QSqlError>
#include <QtSql/QSqlQuery>
#include <QtCore/QUuid>

namespace Ms {

EcDeviceDatabase::EcDeviceDatabase()
    : m_backend(DatabaseBackendFactory::create(DatabaseKind::Sqlite))
{
}

EcDeviceDatabase::~EcDeviceDatabase()
{
    close();
}

bool EcDeviceDatabase::open(const QString &dbPath)
{
    m_lastError.clear();
    if (!m_backend) {
        m_lastError = QStringLiteral("Database backend is null");
        return false;
    }

    DatabaseConnectionConfig cfg;
    cfg.kind = DatabaseKind::Sqlite;
    cfg.sqliteFilePath = dbPath;
    cfg.connectionName = QStringLiteral("equipment_connection_%1")
                             .arg(QUuid::createUuid().toString(QUuid::Id128));

    if (!m_backend->open(cfg)) {
        m_lastError = m_backend->lastErrorText();
        return false;
    }
    return true;
}

bool EcDeviceDatabase::initSchema()
{
    // 开启外键约束
    if (!execSql(QStringLiteral("PRAGMA foreign_keys = ON;")))
        return false;

    if (!execSql(QStringLiteral(
            "CREATE TABLE IF NOT EXISTS ec_device_info ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "device_name TEXT NOT NULL,"
            "serial_number TEXT UNIQUE NOT NULL,"
            "version_major INTEGER NOT NULL,"
            "version_minor INTEGER NOT NULL,"
            "version_sub_minor INTEGER NOT NULL,"
            "build_info TEXT,"
            "full_version TEXT,"
            "hardware_ver TEXT DEFAULT '1.0',"
            "channel_count INTEGER DEFAULT 8,"
            "last_magic_code INTEGER,"
            "gmt_created DATETIME DEFAULT (datetime('now','localtime')),"
            "gmt_modified DATETIME DEFAULT (datetime('now','localtime')),"
            "creator TEXT,"
            "modifier TEXT,"
            "is_deleted INTEGER DEFAULT 0"
            ");")))
        return false;

    if (!execSql(QStringLiteral(
            "CREATE TABLE IF NOT EXISTS ec_device_channel ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "device_id INTEGER NOT NULL,"
            "channel_index INTEGER NOT NULL,"
            "channel_label TEXT,"
            "channel_model TEXT,"
            "channel_serial TEXT,"
            "hw_version TEXT DEFAULT '1.0',"
            "fw_version TEXT DEFAULT '1.0',"
            "channel_status INTEGER DEFAULT 0,"
            "gmt_created DATETIME DEFAULT (datetime('now','localtime')),"
            "gmt_modified DATETIME DEFAULT (datetime('now','localtime')),"
            "creator TEXT,"
            "modifier TEXT,"
            "is_deleted INTEGER DEFAULT 0,"
            "UNIQUE(device_id, channel_index),"
            "FOREIGN KEY (device_id) REFERENCES ec_device_info(id) ON DELETE CASCADE"
            ");")))
        return false;

    if (!execSql(QStringLiteral(
            "CREATE TRIGGER IF NOT EXISTS trg_ec_device_info_gmt_modified "
            "AFTER UPDATE ON ec_device_info "
            "FOR EACH ROW "
            "WHEN NEW.gmt_modified = OLD.gmt_modified "
            "BEGIN "
            "UPDATE ec_device_info "
            "SET gmt_modified = datetime('now', 'localtime') "
            "WHERE id = NEW.id; "
            "END;")))
        return false;

    if (!execSql(QStringLiteral(
            "CREATE TRIGGER IF NOT EXISTS trg_ec_device_channel_gmt_modified "
            "AFTER UPDATE ON ec_device_channel "
            "FOR EACH ROW "
            "WHEN NEW.gmt_modified = OLD.gmt_modified "
            "BEGIN "
            "UPDATE ec_device_channel "
            "SET gmt_modified = datetime('now', 'localtime') "
            "WHERE id = NEW.id; "
            "END;")))
        return false;

    return true;
}

void EcDeviceDatabase::close()
{
    if (m_backend)
        m_backend->close();
}

bool EcDeviceDatabase::isOpen() const
{
    return m_backend && m_backend->isOpen();
}

QString EcDeviceDatabase::lastError() const
{
    return m_lastError;
}

bool EcDeviceDatabase::execSql(const QString &sql)
{
    if (!m_backend || !m_backend->isOpen()) {
        m_lastError = QStringLiteral("Database is not open");
        return false;
    }
    QSqlQuery q(m_backend->database());
    if (!q.exec(sql)) {
        m_lastError = q.lastError().text();
        return false;
    }
    return true;
}

} // namespace Ms

