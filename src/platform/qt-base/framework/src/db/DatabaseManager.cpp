#include "DatabaseManager.h"
#include "PasswordHasher.h"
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

QString mapTaskStatusText(const QString& statusRaw)
{
    const QString s = statusRaw.trimmed().toLower();
    if (s == QLatin1String("running"))
        return QStringLiteral("进行中");
    if (s == QLatin1String("finished") || s == QLatin1String("completed"))
        return QStringLiteral("已完成");
    if (s == QLatin1String("cancelled") || s == QLatin1String("canceled"))
        return QStringLiteral("已取消");
    if (s == QLatin1String("draft"))
        return QStringLiteral("草稿");
    return statusRaw.trimmed().isEmpty() ? QStringLiteral("未知") : statusRaw.trimmed();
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
    clearSession();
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

    // sys_user
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_user ("
            "user_uid INTEGER PRIMARY KEY AUTOINCREMENT, "
            "user_id TEXT NOT NULL UNIQUE, "
            "username TEXT NOT NULL UNIQUE, "
            "full_name TEXT NOT NULL, "
            "password_hash TEXT NOT NULL, "
            "department TEXT, "
            "expiry_date DATE, "
            "status TEXT DEFAULT 'enabled', "
            "pwd_fail_count INTEGER DEFAULT 0, "
            "lock_until DATETIME, "
            "remark TEXT, "
            "must_change_password INTEGER DEFAULT 0, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_user:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_user_id ON sys_user (user_id)");
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_user_name ON sys_user (username)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_user_login ON sys_user (username, status, is_deleted)");

    if (!q.exec(QStringLiteral("ALTER TABLE sys_user ADD COLUMN must_change_password INTEGER DEFAULT 0"))) {
        const QString alterErr = q.lastError().text();
        if (!alterErr.contains(QStringLiteral("duplicate column name"), Qt::CaseInsensitive)) {
            Logger_WarnM("system", "DatabaseManager", "ALTER sys_user.must_change_password: %s", qPrintable(alterErr));
        }
    }

    // sys_dept
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_dept ("
            "dept_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "dept_name TEXT NOT NULL UNIQUE, "
            "parent_id INTEGER DEFAULT 0, "
            "description TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_dept:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_dept_name ON sys_dept (dept_name) WHERE is_deleted = 0");

    // sys_role
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_role ("
            "role_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "role_name TEXT NOT NULL UNIQUE, "
            "is_default INTEGER DEFAULT 0, "
            "description TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_role:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_role_name ON sys_role (role_name)");

    // sys_user_role
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_user_role ("
            "user_uid INTEGER REFERENCES sys_user(user_uid), "
            "role_id INTEGER REFERENCES sys_role(role_id), "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "PRIMARY KEY (user_uid, role_id))")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_user_role:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_ur_role_id ON sys_user_role (role_id) WHERE is_deleted = 0");

    // sys_function
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_function ("
            "func_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "func_name TEXT NOT NULL, "
            "func_key TEXT NOT NULL UNIQUE, "
            "module_name TEXT, "
            "parent_id INTEGER DEFAULT 0, "
            "remark TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_function:", qPrintable(q.lastError().text()));
        return false;
    }

    // sys_role_function
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_role_function ("
            "role_id INTEGER REFERENCES sys_role(role_id), "
            "func_id INTEGER REFERENCES sys_function(func_id), "
            "PRIMARY KEY (role_id, func_id))")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_role_function:", qPrintable(q.lastError().text()));
        return false;
    }

    // sys_permission
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_permission ("
            "perm_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "module_name TEXT NOT NULL, "
            "perm_name TEXT NOT NULL, "
            "perm_code TEXT NOT NULL UNIQUE, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_permission:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_perm_code ON sys_permission (perm_code)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_perm_module ON sys_permission (module_name)");

    // sys_function_permission
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_function_permission ("
            "func_id INTEGER NOT NULL, "
            "perm_id INTEGER NOT NULL, "
            "PRIMARY KEY (func_id, perm_id))")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_function_permission:", qPrintable(q.lastError().text()));
        return false;
    }

    // sys_audit_trail
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_audit_trail ("
            "audit_uid INTEGER PRIMARY KEY AUTOINCREMENT, "
            "audit_id TEXT NOT NULL UNIQUE, "
            "op_timestamp DATETIME NOT NULL, "
            "user_info TEXT NOT NULL, "
            "op_type TEXT NOT NULL, "
            "op_object TEXT, "
            "old_value TEXT, "
            "new_value TEXT, "
            "terminal_info TEXT, "
            "op_result TEXT, "
            "record_hash TEXT NOT NULL, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_audit_trail:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_audit_id ON sys_audit_trail (audit_id)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_audit_ts ON sys_audit_trail (op_timestamp)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_audit_user ON sys_audit_trail (user_info)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_audit_type ON sys_audit_trail (op_type)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_audit_search ON sys_audit_trail (op_timestamp, user_info, op_type)");

    // sys_electronic_signatures
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_electronic_signatures ("
            "sig_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "user_uid INTEGER REFERENCES sys_user(user_uid), "
            "action_type TEXT NOT NULL, "
            "reason TEXT, "
            "data_ref_id TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_electronic_signatures:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_sig_ref ON sys_electronic_signatures (data_ref_id)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_sig_user ON sys_electronic_signatures (user_uid)");

    // sys_security_policies
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_security_policies ("
            "policy_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "policy_key TEXT NOT NULL UNIQUE, "
            "policy_value TEXT NOT NULL, "
            "default_value TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_security_policies:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_policy_key ON sys_security_policies (policy_key)");
    if (!q.exec("ALTER TABLE sys_security_policies ADD COLUMN default_value TEXT")) {
        if (!q.lastError().text().contains("duplicate column name", Qt::CaseInsensitive)) {
            Logger_WarnM("system", "DatabaseManager", "Failed to add default_value column: %s", qPrintable(q.lastError().text()));
        }
    }
    q.exec("UPDATE sys_security_policies SET default_value = policy_value WHERE default_value IS NULL");

    // sys_login_logs
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_login_logs ("
            "log_uid INTEGER PRIMARY KEY AUTOINCREMENT, "
            "username TEXT NOT NULL, "
            "login_time DATETIME, "
            "logout_time DATETIME, "
            "login_status TEXT, "
            "fail_reason TEXT, "
            "logout_type TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_login_logs:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_login_time ON sys_login_logs (login_time)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_login_user ON sys_login_logs (username)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_login_status ON sys_login_logs (login_status) WHERE login_status != '成功'");

    // sys_dict
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_dict ("
            "dict_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "dict_key TEXT NOT NULL UNIQUE, "
            "dict_name TEXT NOT NULL, "
            "remark TEXT, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_dict:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE UNIQUE INDEX IF NOT EXISTS uk_sys_dict_key ON sys_dict (dict_key)");

    // sys_dict_item
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS sys_dict_item ("
            "item_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "dict_key TEXT NOT NULL, "
            "item_code TEXT NOT NULL, "
            "item_name TEXT NOT NULL, "
            "sort_no INTEGER DEFAULT 0, "
            "is_deleted INTEGER DEFAULT 0, "
            "creator TEXT, modifier TEXT, "
            "gmt_created DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP, "
            "UNIQUE (dict_key, item_code))")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create sys_dict_item:", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_sys_dict_item_key ON sys_dict_item (dict_key) WHERE is_deleted = 0");

    if (!initSettingsSchema(db)) {
        return false;
    }

    // 初始化默认密码策略
    QSqlQuery pol(db);
    pol.prepare(
        "INSERT OR IGNORE INTO sys_security_policies "
        "(policy_key, policy_value, default_value, is_deleted, creator, modifier) "
        "VALUES (:k, :v, :d, 0, 'system', 'system')");
    struct PolicySeed { const char* key; const char* value; } seeds[] = {
        {"password_min_length", "8"},
        {"password_complexity", "alpha_num"},
        {"password_expiry_days", "90"},
        {"login_fail_lock_count", "5"},
        {"login_lock_minutes", "30"},
        {"password_history_limit", "3"}
    };
    for (const PolicySeed &s : seeds) {
        pol.bindValue(":k", QString::fromUtf8(s.key));
        pol.bindValue(":v", QString::fromUtf8(s.value));
        pol.bindValue(":d", QString::fromUtf8(s.value));
        pol.exec();
    }

    // 初始化数据字典
    QSqlQuery dict(db);
    dict.prepare(
        "INSERT OR IGNORE INTO sys_dict (dict_key, dict_name, remark, creator, modifier) "
        "VALUES ('sys_role_is_default', '角色是否系统预设', '用于区分系统预设角色与自定义角色', 'system', 'system')");
    dict.exec();

    QSqlQuery item(db);
    item.prepare(
        "INSERT OR IGNORE INTO sys_dict_item (dict_key, item_code, item_name, sort_no, creator, modifier) "
        "VALUES ('sys_role_is_default', :code, :name, :sort, 'system', 'system')");
    struct DictItem { const char* code; const char* name; int sort; } dictItems[] = {
        {"1", "系统预设", 1},
        {"0", "自定义", 2}
    };
    for (const DictItem &di : dictItems) {
        item.bindValue(":code", QString::fromUtf8(di.code));
        item.bindValue(":name", QString::fromUtf8(di.name));
        item.bindValue(":sort", di.sort);
        item.exec();
    }

    // 系统预设默认角色
    QSqlQuery role(db);
    role.prepare(
        "INSERT OR IGNORE INTO sys_role (role_name, is_default, description, is_deleted, creator, modifier) "
        "VALUES (:name, 1, :desc, 0, 'system', 'system')");
    struct RoleSeed {
        const char* name;
        const char* desc;
    } roleSeeds[] = {
        {"管理员", "全部系统权限"},
        {"主管", "审计权限及部分管理权限"},
        {"操作员", "实验操作权限"},
        {"查看者", "只读权限"},
        {"维护人员", "现场维护：调谐与多模块导航、系统壳菜单、安全审计只读、调谐维护门限"}
    };
    for (const RoleSeed &rs : roleSeeds) {
        role.bindValue(":name", QString::fromUtf8(rs.name));
        role.bindValue(":desc", QString::fromUtf8(rs.desc));
        role.exec();
    }

    // 默认管理员账号
    QSqlQuery admin(db);
    admin.prepare(
        "INSERT OR IGNORE INTO sys_user (user_id, username, full_name, password_hash, department, status, is_deleted, creator, modifier, "
        "must_change_password) "
        "VALUES ('USER-0001', 'admin', '系统管理员', :pwd, '', 'enabled', 0, 'system', 'system', 1)");
    admin.bindValue(QStringLiteral(":pwd"), PasswordHasher::hashPassword(QStringLiteral("CHANGEME")));
    admin.exec();
    q.exec("INSERT OR IGNORE INTO sys_user_role (user_uid, role_id, is_deleted, creator, modifier) "
           "SELECT u.user_uid, r.role_id, 0, 'system', 'system' FROM sys_user u, sys_role r "
           "WHERE u.username='admin' AND u.is_deleted=0 AND r.role_name='管理员' AND r.is_deleted=0");

    // 主导航功能点（func_key）与各预设角色授权
    {
        QSqlQuery fn(db);
        fn.prepare(
            "INSERT OR IGNORE INTO sys_function (func_name, func_key, module_name, parent_id, remark, is_deleted, creator, modifier) "
            "VALUES (:n, :k, :m, 0, '', 0, 'system', 'system')");
        struct NavFunc {
            const char* n;
            const char* k;
            const char* m;
        } navFuncs[] = {
            {"用户管理", "nav.user", "导航"},
            {"角色管理", "nav.role", "导航"},
            {"功能管理", "nav.func", "导航"},
            {"安全审计", "nav.audit", "导航"},
            {"系统日志", "nav.log", "导航"},
            {"系统设置", "nav.settings", "导航"},
            {"首页", "nav.home", "导航"},
            {"关于", "nav.about", "导航"},
            {"License", "nav.license", "导航"},
            {"实验", "nav.ms_core", "导航"},
            {"调谐校准", "nav.tune_calib", "导航"},
            {"采集", "nav.ms_acquire_core", "导航"},
            {"数据", "nav.process_core", "导航"},
            {"壳-首页组", "nav.shell.home", "导航"},
            {"壳-系统组", "nav.shell.system", "导航"},
            {"壳-帮助组", "nav.shell.help", "导航"},
        };
        for (const NavFunc& nf : navFuncs) {
            fn.bindValue(QStringLiteral(":n"), QString::fromUtf8(nf.n));
            fn.bindValue(QStringLiteral(":k"), QString::fromUtf8(nf.k));
            fn.bindValue(QStringLiteral(":m"), QString::fromUtf8(nf.m));
            fn.exec();
        }
        struct ActionFunc {
            const char* n;
            const char* k;
            const char* m;
        } actionFuncs[] = {
            {"调谐：维护模式/绕过就绪门限", "action.tune.override_ready_gate", "调谐"},
        };
        for (const ActionFunc& af : actionFuncs) {
            fn.bindValue(QStringLiteral(":n"), QString::fromUtf8(af.n));
            fn.bindValue(QStringLiteral(":k"), QString::fromUtf8(af.k));
            fn.bindValue(QStringLiteral(":m"), QString::fromUtf8(af.m));
            fn.exec();
        }
        q.exec(
            "INSERT OR IGNORE INTO sys_role_function (role_id, func_id) "
            "SELECT r.role_id, f.func_id FROM sys_role r, sys_function f "
            "WHERE r.role_name = '管理员' AND r.is_deleted = 0 AND f.func_key LIKE 'nav.%' AND f.is_deleted = 0");
        q.exec(
            "INSERT OR IGNORE INTO sys_role_function (role_id, func_id) "
            "SELECT r.role_id, f.func_id FROM sys_role r, sys_function f "
            "WHERE r.role_name = '管理员' AND r.is_deleted = 0 AND f.func_key LIKE 'action.%' AND f.is_deleted = 0");
        q.exec(
            "INSERT OR IGNORE INTO sys_role_function (role_id, func_id) "
            "SELECT r.role_id, f.func_id FROM sys_role r, sys_function f "
            "WHERE r.role_name = '主管' AND r.is_deleted = 0 AND f.func_key IN "
            "('nav.user','nav.role','nav.audit','nav.log','nav.settings','nav.home','nav.ms_core','nav.tune_calib',"
            "'nav.ms_acquire_core','nav.process_core','nav.shell.home','nav.shell.system','nav.shell.help','nav.about','nav.license',"
            "'action.tune.override_ready_gate') "
            "AND f.is_deleted = 0");
        q.exec(
            "INSERT OR IGNORE INTO sys_role_function (role_id, func_id) "
            "SELECT r.role_id, f.func_id FROM sys_role r, sys_function f "
            "WHERE r.role_name = '查看者' AND r.is_deleted = 0 AND f.func_key IN ('nav.audit','nav.log') AND f.is_deleted = 0");
        q.exec(
            "INSERT OR IGNORE INTO sys_role_function (role_id, func_id) "
            "SELECT r.role_id, f.func_id FROM sys_role r, sys_function f "
            "WHERE r.role_name = '维护人员' AND r.is_deleted = 0 AND f.func_key IN ("
            "'nav.func','nav.log','nav.settings','nav.audit',"
            "'nav.home','nav.ms_core','nav.tune_calib','nav.ms_acquire_core','nav.process_core',"
            "'nav.shell.home','nav.shell.system','nav.shell.help','nav.about','nav.license',"
            "'action.tune.override_ready_gate') AND f.is_deleted = 0");
        q.exec(
            "INSERT OR IGNORE INTO sys_role_function (role_id, func_id) "
            "SELECT r.role_id, f.func_id FROM sys_role r, sys_function f "
            "WHERE r.role_name = '操作员' AND r.is_deleted = 0 AND f.func_key IN "
            "('nav.home','nav.ms_core','nav.tune_calib','nav.ms_acquire_core','nav.process_core',"
            "'nav.shell.home','nav.shell.system','nav.shell.help','nav.about','nav.license','nav.settings','nav.audit','nav.log') "
            "AND f.is_deleted = 0");
    }

    // —— Phase B：调谐 / 质量校准 / QC 吊销（与 docs/database-schema-design.md §4.7 对齐，表前缀 ms_）
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS ms_tune_session ("
            "id TEXT PRIMARY KEY, "
            "instrument_id TEXT, "
            "instrument_serial TEXT, "
            "method_id TEXT, "
            "method_version_label TEXT, "
            "started_at TEXT NOT NULL, "
            "ended_at TEXT, "
            "state TEXT, "
            "polarity TEXT, "
            "scan_mode TEXT, "
            "mass_axis TEXT, "
            "mrm_ion_pairs_json TEXT, "
            "tune_disk_result_path TEXT, "
            "operator_user TEXT, "
            "created_at TEXT NOT NULL, "
            "extra_context_json TEXT)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create ms_tune_session: %s", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_tune_session_started ON ms_tune_session (started_at DESC)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_tune_session_inst ON ms_tune_session (instrument_serial, started_at DESC)");

    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS ms_tune_history_entry ("
            "id TEXT PRIMARY KEY, "
            "tune_session_id TEXT NOT NULL, "
            "occurred_at TEXT NOT NULL, "
            "score INTEGER, "
            "qualified INTEGER NOT NULL DEFAULT 0, "
            "metrics_json TEXT, "
            "profile_json TEXT, "
            "context_json TEXT)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create ms_tune_history_entry: %s", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_tune_hist_session ON ms_tune_history_entry (tune_session_id, occurred_at DESC)");

    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS ms_mass_calibration ("
            "id TEXT PRIMARY KEY, "
            "instrument_serial TEXT, "
            "method_id TEXT, "
            "method_version_label TEXT, "
            "polarity TEXT, "
            "mass_axis TEXT, "
            "scan_mode TEXT, "
            "mrm_ion_pairs_json TEXT, "
            "valid_from TEXT, "
            "valid_until TEXT, "
            "ppm_tolerance REAL, "
            "fit_type TEXT, "
            "comp_offset REAL, "
            "comp_slope REAL, "
            "comp_quad_a REAL DEFAULT 0, "
            "qualified INTEGER NOT NULL DEFAULT 0, "
            "status_note TEXT, "
            "operator_user TEXT, "
            "data_storage_root TEXT, "
            "created_at TEXT NOT NULL, "
            "source_label TEXT)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create ms_mass_calibration: %s", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_mass_cal_created ON ms_mass_calibration (created_at DESC)");
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_mass_cal_inst ON ms_mass_calibration (instrument_serial, created_at DESC)");

    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS ms_mass_calibration_point ("
            "id TEXT PRIMARY KEY, "
            "calibration_id TEXT NOT NULL, "
            "nominal_mass REAL, "
            "measured_mass REAL, "
            "delta_ppm REAL, "
            "remark TEXT, "
            "sort_order INTEGER NOT NULL DEFAULT 0)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create ms_mass_calibration_point: %s", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_mass_cal_pt ON ms_mass_calibration_point (calibration_id, sort_order)");

    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS ms_qc_tune_cal_decision ("
            "id TEXT PRIMARY KEY, "
            "occurred_at TEXT NOT NULL, "
            "instrument_serial TEXT, "
            "suspend_tune INTEGER NOT NULL DEFAULT 0, "
            "suspend_cal INTEGER NOT NULL DEFAULT 0, "
            "reason TEXT, "
            "rule_type TEXT, "
            "rule_threshold REAL, "
            "observed_value REAL, "
            "sample_name TEXT, "
            "metrics_json TEXT, "
            "actor_user TEXT)")) {
        Logger_ErrorM("system", "DatabaseManager", "Failed to create ms_qc_tune_cal_decision: %s", qPrintable(q.lastError().text()));
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_ms_qc_decision_inst_time ON ms_qc_tune_cal_decision (instrument_serial, occurred_at DESC)");

    q.exec("INSERT OR REPLACE INTO schema_info (key, value) VALUES ('ms_tune_calib_schema', '1')");

    Logger_InfoM("system", "DatabaseManager", "Database schema initialized");
    return true;
}

QString DatabaseManager::msTuneSessionStart(const QVariantMap &row)
{
    if (!isDatabaseOpen())
        return {};
    const QSqlDatabase db = sqlDatabase();
    if (db.driverName() != QLatin1String("QSQLITE"))
        return {};

    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString now = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
    const QString started = row.value(QStringLiteral("started_at")).toString().trimmed().isEmpty()
        ? now
        : row.value(QStringLiteral("started_at")).toString();
    const QString state = row.value(QStringLiteral("state")).toString().trimmed().isEmpty()
        ? QStringLiteral("running")
        : row.value(QStringLiteral("state")).toString();

    QSqlQuery q(db);
    q.prepare(
        "INSERT INTO ms_tune_session (id, instrument_id, instrument_serial, method_id, method_version_label, "
        "started_at, state, polarity, scan_mode, mass_axis, mrm_ion_pairs_json, operator_user, created_at, extra_context_json) "
        "VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)");
    q.addBindValue(id);
    q.addBindValue(row.value(QStringLiteral("instrument_id")).toString());
    q.addBindValue(row.value(QStringLiteral("instrument_serial")).toString());
    q.addBindValue(row.value(QStringLiteral("method_id")).toString());
    q.addBindValue(row.value(QStringLiteral("method_version_label")).toString());
    q.addBindValue(started);
    q.addBindValue(state);
    q.addBindValue(row.value(QStringLiteral("polarity")).toString());
    q.addBindValue(row.value(QStringLiteral("scan_mode")).toString());
    q.addBindValue(row.value(QStringLiteral("mass_axis")).toString());
    q.addBindValue(row.value(QStringLiteral("mrm_ion_pairs_json")).toString());
    q.addBindValue(row.value(QStringLiteral("operator_user")).toString());
    q.addBindValue(now);
    q.addBindValue(row.value(QStringLiteral("extra_context_json")).toString());
    if (!q.exec()) {
        Logger_ErrorM("system", "DatabaseManager", "msTuneSessionStart: %s", qPrintable(q.lastError().text()));
        return {};
    }
    return id;
}

bool DatabaseManager::msTuneSessionEnd(const QString &sessionId, const QString &state, const QString &endedAtIsoUtc,
    const QString &tuneDiskResultPath)
{
    if (sessionId.isEmpty() || !isDatabaseOpen())
        return false;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "UPDATE ms_tune_session SET ended_at = ?, state = ?, tune_disk_result_path = COALESCE(?, tune_disk_result_path) "
        "WHERE id = ?");
    q.addBindValue(endedAtIsoUtc);
    q.addBindValue(state);
    q.addBindValue(tuneDiskResultPath.isEmpty() ? QVariant() : QVariant(tuneDiskResultPath));
    q.addBindValue(sessionId);
    if (!q.exec()) {
        Logger_ErrorM("system", "DatabaseManager", "msTuneSessionEnd: %s", qPrintable(q.lastError().text()));
        return false;
    }
    return true;
}

bool DatabaseManager::msInsertTuneHistoryEntry(const QString &sessionId, int score, bool qualified,
    const QString &metricsJson, const QString &profileJson, const QString &contextJson, const QString &occurredAtIsoUtc)
{
    if (sessionId.isEmpty() || !isDatabaseOpen())
        return false;
    const QString eid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString t = occurredAtIsoUtc.isEmpty() ? QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs) : occurredAtIsoUtc;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO ms_tune_history_entry (id, tune_session_id, occurred_at, score, qualified, metrics_json, profile_json, "
        "context_json) VALUES (?,?,?,?,?,?,?,?)");
    q.addBindValue(eid);
    q.addBindValue(sessionId);
    q.addBindValue(t);
    q.addBindValue(score);
    q.addBindValue(qualified ? 1 : 0);
    q.addBindValue(metricsJson);
    q.addBindValue(profileJson);
    q.addBindValue(contextJson);
    if (!q.exec()) {
        Logger_ErrorM("system", "DatabaseManager", "msInsertTuneHistoryEntry: %s", qPrintable(q.lastError().text()));
        return false;
    }
    return true;
}

QString DatabaseManager::msInsertMassCalibration(const QVariantMap &meta, const QVariantList &points)
{
    if (!isDatabaseOpen())
        return {};
    QSqlDatabase db = sqlDatabase();
    if (db.driverName() != QLatin1String("QSQLITE"))
        return {};

    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString now = meta.value(QStringLiteral("created_at")).toString().trimmed().isEmpty()
        ? QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs)
        : meta.value(QStringLiteral("created_at")).toString();

    QSqlQuery q(db);
    if (!db.transaction()) {
        Logger_ErrorM("system", "DatabaseManager", "msInsertMassCalibration: transaction begin failed");
        return {};
    }

    q.prepare(
        "INSERT INTO ms_mass_calibration (id, instrument_serial, method_id, method_version_label, polarity, mass_axis, "
        "scan_mode, mrm_ion_pairs_json, valid_from, valid_until, ppm_tolerance, fit_type, comp_offset, comp_slope, "
        "comp_quad_a, qualified, status_note, operator_user, data_storage_root, created_at, source_label) "
        "VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)");
    q.addBindValue(id);
    q.addBindValue(meta.value(QStringLiteral("instrument_serial")).toString());
    q.addBindValue(meta.value(QStringLiteral("method_id")).toString());
    q.addBindValue(meta.value(QStringLiteral("method_version_label")).toString());
    q.addBindValue(meta.value(QStringLiteral("polarity")).toString());
    q.addBindValue(meta.value(QStringLiteral("mass_axis")).toString());
    q.addBindValue(meta.value(QStringLiteral("scan_mode")).toString());
    q.addBindValue(meta.value(QStringLiteral("mrm_ion_pairs_json")).toString());
    q.addBindValue(meta.value(QStringLiteral("valid_from")).toString());
    q.addBindValue(meta.value(QStringLiteral("valid_until")).toString());
    q.addBindValue(meta.value(QStringLiteral("ppm_tolerance")).toDouble());
    q.addBindValue(meta.value(QStringLiteral("fit_type")).toString());
    q.addBindValue(meta.value(QStringLiteral("comp_offset")).toDouble());
    q.addBindValue(meta.value(QStringLiteral("comp_slope")).toDouble());
    q.addBindValue(meta.value(QStringLiteral("comp_quad_a")).toDouble());
    q.addBindValue(meta.value(QStringLiteral("qualified")).toBool() ? 1 : 0);
    q.addBindValue(meta.value(QStringLiteral("status_note")).toString());
    q.addBindValue(meta.value(QStringLiteral("operator_user")).toString());
    q.addBindValue(meta.value(QStringLiteral("data_storage_root")).toString());
    q.addBindValue(now);
    q.addBindValue(meta.value(QStringLiteral("source_label")).toString());
    if (!q.exec()) {
        Logger_ErrorM("system", "DatabaseManager", "msInsertMassCalibration: %s", qPrintable(q.lastError().text()));
        db.rollback();
        return {};
    }

    int order = 0;
    for (const QVariant &pv : points) {
        const QVariantMap p = pv.toMap();
        const QString pid = QUuid::createUuid().toString(QUuid::WithoutBraces);
        q.prepare(
            "INSERT INTO ms_mass_calibration_point (id, calibration_id, nominal_mass, measured_mass, delta_ppm, remark, "
            "sort_order) VALUES (?,?,?,?,?,?,?)");
        q.addBindValue(pid);
        q.addBindValue(id);
        q.addBindValue(p.value(QStringLiteral("nominal_mass")).toDouble());
        q.addBindValue(p.value(QStringLiteral("measured_mass")).toDouble());
        q.addBindValue(p.value(QStringLiteral("delta_ppm")).toDouble());
        q.addBindValue(p.value(QStringLiteral("remark")).toString());
        q.addBindValue(order);
        if (!q.exec()) {
            Logger_ErrorM("system", "DatabaseManager", "msInsertMassCalibration point: %s", qPrintable(q.lastError().text()));
            db.rollback();
            return {};
        }
        ++order;
    }

    if (!db.commit()) {
        Logger_ErrorM("system", "DatabaseManager", "msInsertMassCalibration: commit failed");
        db.rollback();
        return {};
    }
    return id;
}

bool DatabaseManager::msInsertQcTuneCalDecision(const QVariantMap &row)
{
    if (!isDatabaseOpen())
        return false;
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString now = row.value(QStringLiteral("occurred_at")).toString().trimmed().isEmpty()
        ? QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs)
        : row.value(QStringLiteral("occurred_at")).toString();
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO ms_qc_tune_cal_decision (id, occurred_at, instrument_serial, suspend_tune, suspend_cal, reason, "
        "rule_type, rule_threshold, observed_value, sample_name, metrics_json, actor_user) "
        "VALUES (?,?,?,?,?,?,?,?,?,?,?,?)");
    q.addBindValue(id);
    q.addBindValue(now);
    q.addBindValue(row.value(QStringLiteral("instrument_serial")).toString());
    q.addBindValue(row.value(QStringLiteral("suspend_tune")).toBool() ? 1 : 0);
    q.addBindValue(row.value(QStringLiteral("suspend_cal")).toBool() ? 1 : 0);
    q.addBindValue(row.value(QStringLiteral("reason")).toString());
    q.addBindValue(row.value(QStringLiteral("rule_type")).toString());
    q.addBindValue(row.value(QStringLiteral("rule_threshold")).toDouble());
    q.addBindValue(row.value(QStringLiteral("observed_value")).toDouble());
    q.addBindValue(row.value(QStringLiteral("sample_name")).toString());
    q.addBindValue(row.value(QStringLiteral("metrics_json")).toString());
    q.addBindValue(row.value(QStringLiteral("actor_user")).toString());
    if (!q.exec()) {
        Logger_ErrorM("system", "DatabaseManager", "msInsertQcTuneCalDecision: %s", qPrintable(q.lastError().text()));
        return false;
    }
    return true;
}

QVariantMap DatabaseManager::msLatestQcTuneCalSuspension(const QString &instrumentSerial) const
{
    QVariantMap out;
    out.insert(QStringLiteral("suspend_tune"), false);
    out.insert(QStringLiteral("suspend_cal"), false);
    if (!isDatabaseOpen())
        return out;

    auto fillFromQuery = [](QSqlQuery &q) -> QVariantMap {
        QVariantMap m;
        if (!q.next())
            return m;
        m.insert(QStringLiteral("suspend_tune"), q.value(0).toInt() != 0);
        m.insert(QStringLiteral("suspend_cal"), q.value(1).toInt() != 0);
        m.insert(QStringLiteral("reason"), q.value(2).toString());
        m.insert(QStringLiteral("rule_type"), q.value(3).toString());
        m.insert(QStringLiteral("rule_threshold"), q.value(4).toDouble());
        m.insert(QStringLiteral("observed_value"), q.value(5).toDouble());
        m.insert(QStringLiteral("occurred_at"), q.value(6).toString());
        m.insert(QStringLiteral("sample_name"), q.value(7).toString());
        return m;
    };

    const QString serial = instrumentSerial.trimmed();
    QSqlQuery q(sqlDatabase());
    if (!serial.isEmpty()) {
        q.prepare(
            "SELECT suspend_tune, suspend_cal, reason, rule_type, rule_threshold, observed_value, occurred_at, sample_name "
            "FROM ms_qc_tune_cal_decision WHERE instrument_serial = ? ORDER BY occurred_at DESC LIMIT 1");
        q.addBindValue(serial);
        if (q.exec()) {
            const QVariantMap r = fillFromQuery(q);
            if (!r.isEmpty())
                return r;
        }
    }

    QSqlQuery q2(sqlDatabase());
    q2.prepare(
        "SELECT suspend_tune, suspend_cal, reason, rule_type, rule_threshold, observed_value, occurred_at, sample_name "
        "FROM ms_qc_tune_cal_decision WHERE instrument_serial IS NULL OR instrument_serial = '' ORDER BY occurred_at DESC "
        "LIMIT 1");
    if (q2.exec()) {
        const QVariantMap r = fillFromQuery(q2);
        if (!r.isEmpty())
            return r;
    }
    return out;
}

QJsonArray DatabaseManager::queryEcHomeDevices(int limit) const
{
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
}

QVariantMap DatabaseManager::queryEcActiveDevice() const
{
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
}

QJsonArray DatabaseManager::queryEcHomeRecentExperiments(int limit) const
{
    QJsonArray out;
    if (!isDatabaseOpen())
        return out;

    const QSqlDatabase db = sqlDatabase();
    if (db.driverName() != QLatin1String("QSQLITE"))
        return out;
    if (!sqliteTableExists(db, QStringLiteral("exp_task")))
        return out;

    const bool hasMethodTable = sqliteTableExists(db, QStringLiteral("ec_method"));

    QSqlQuery q(db);
    if (hasMethodTable) {
        q.prepare(
            "SELECT t.task_code, t.task_name, t.task_status, t.operator_name, "
            "COALESCE(t.gmt_modified, t.gmt_created, ''), "
            "COALESCE(m.method_name_cn, m.method_code, ''), "
            "COALESCE(t.remark, '') "
            "FROM exp_task t "
            "LEFT JOIN ec_method m ON m.id = t.method_id AND COALESCE(m.is_deleted, 0) = 0 "
            "WHERE COALESCE(t.is_deleted, 0) = 0 "
            "ORDER BY datetime(COALESCE(t.gmt_modified, t.gmt_created, '1970-01-01 00:00:00')) DESC "
            "LIMIT ?");
    } else {
        q.prepare(
            "SELECT t.task_code, t.task_name, t.task_status, t.operator_name, "
            "COALESCE(t.gmt_modified, t.gmt_created, ''), "
            "'' AS method_name, "
            "COALESCE(t.remark, '') "
            "FROM exp_task t "
            "WHERE COALESCE(t.is_deleted, 0) = 0 "
            "ORDER BY datetime(COALESCE(t.gmt_modified, t.gmt_created, '1970-01-01 00:00:00')) DESC "
            "LIMIT ?");
    }
    q.addBindValue(limit > 0 ? limit : 1);
    if (!q.exec()) {
        Logger_WarnM("system", "DatabaseManager", "queryEcHomeRecentExperiments failed: %s", qPrintable(q.lastError().text()));
        return out;
    }

    while (q.next()) {
        QJsonObject obj;
        obj.insert(QStringLiteral("task_code"), q.value(0).toString());
        obj.insert(QStringLiteral("task_name"), q.value(1).toString());
        obj.insert(QStringLiteral("task_status"), q.value(2).toString());
        obj.insert(QStringLiteral("task_status_text"), mapTaskStatusText(q.value(2).toString()));
        obj.insert(QStringLiteral("operator_name"), q.value(3).toString());
        obj.insert(QStringLiteral("occurred_at"), q.value(4).toString());
        obj.insert(QStringLiteral("method_name"), q.value(5).toString());
        obj.insert(QStringLiteral("remark"), q.value(6).toString());
        out.append(obj);
    }
    return out;
}

QVariantMap DatabaseManager::queryEcDeviceExperimentStatistics(const QString &deviceSerial) const
{
    QVariantMap out;
    out.insert(QStringLiteral("visible"), false);

    const QString serial = deviceSerial.trimmed();
    if (serial.isEmpty())
        return out;

    // Mock：按设备序列号生成稳定但不同的统计数据，便于联调 UI。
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

QVariantList DatabaseManager::queryEcManagementDevices() const
{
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
}

bool DatabaseManager::deleteEcDevice(const QString &deviceSerial)
{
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
    out.insert(QStringLiteral("devices"), buildMockEcOnlineDevicesForAddDialog(s_scanGeneration));
    return out;
}
