#include "../DatabaseManager.h"
#include "../PasswordHasher.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QSqlRecord>
#include <QDateTime>
#include "LoggerDll.h"
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonValue>
#include <QMap>
#include <QFile>
#include <QTextStream>
#include <QStringList>
#include <QStringConverter>

namespace {

QJsonArray queryToJsonArray(QSqlQuery& q)
{
    QJsonArray arr;
    QSqlRecord rec = q.record();
    int colCount = rec.count();
    while (q.next()) {
        QJsonObject obj;
        for (int i = 0; i < colCount; ++i) {
            obj.insert(rec.fieldName(i), QJsonValue::fromVariant(q.value(i)));
        }
        arr.append(obj);
    }
    return arr;
}

QJsonObject singleRowToJsonObject(QSqlQuery& q)
{
    QJsonObject obj;
    if (!q.next()) return obj;
    QSqlRecord rec = q.record();
    for (int i = 0; i < rec.count(); ++i) {
        obj.insert(rec.fieldName(i), QJsonValue::fromVariant(q.value(i)));
    }
    return obj;
}

} // namespace

// === sys_user ===

qint64 DatabaseManager::createUser(const QVariantMap& userData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return -1;
    }
    QSqlQuery q(sqlDatabase());
    const QString pwdRaw = userData.value(QStringLiteral("password_hash")).toString();
    const QString storedPwd = PasswordHasher::isModernHash(pwdRaw) ? pwdRaw : PasswordHasher::hashPassword(pwdRaw);

    q.prepare(
        "INSERT INTO sys_user (user_id, username, full_name, password_hash, department, expiry_date, status, "
        "pwd_fail_count, lock_until, remark, is_deleted, creator, modifier, must_change_password) "
        "VALUES (:user_id, :username, :full_name, :password_hash, :department, :expiry_date, :status, "
        ":pwd_fail_count, :lock_until, :remark, :is_deleted, :creator, :modifier, :must_change_password)");
    q.bindValue(":user_id", userData.value("user_id"));
    q.bindValue(":username", userData.value("username"));
    q.bindValue(":full_name", userData.value("full_name"));
    q.bindValue(":password_hash", storedPwd);
    q.bindValue(":department", userData.value("department"));
    q.bindValue(":expiry_date", userData.value("expiry_date"));
    q.bindValue(":status", userData.value("status", "enabled"));
    q.bindValue(":pwd_fail_count", userData.value("pwd_fail_count", 0));
    q.bindValue(":lock_until", userData.value("lock_until"));
    q.bindValue(":remark", userData.value("remark"));
    q.bindValue(":is_deleted", userData.value("is_deleted", 0));
    q.bindValue(":creator", userData.value("creator"));
    q.bindValue(":modifier", userData.value("modifier"));
    q.bindValue(":must_change_password", userData.value(QStringLiteral("must_change_password"), 1));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to create sys_user:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return -1;
    }
    const qint64 newUid = q.lastInsertId().toLongLong();
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("创建用户"), QStringLiteral("成功"),
        QStringLiteral("username=%1;user_uid=%2")
            .arg(userData.value(QStringLiteral("username")).toString())
            .arg(newUid),
        QString());
    return newUid;
}

bool DatabaseManager::updateUser(qint64 userUid, const QVariantMap& userData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    const QString pwdRaw = userData.value(QStringLiteral("password_hash")).toString();
    const bool setPwd = userData.contains(QStringLiteral("password_hash")) && !pwdRaw.trimmed().isEmpty();

    QSqlQuery q(sqlDatabase());
    if (setPwd) {
        const QString storedPwd = PasswordHasher::isModernHash(pwdRaw) ? pwdRaw : PasswordHasher::hashPassword(pwdRaw);
        q.prepare(
            "UPDATE sys_user SET user_id=:user_id, username=:username, full_name=:full_name, "
            "password_hash=:password_hash, department=:department, expiry_date=:expiry_date, "
            "status=:status, pwd_fail_count=:pwd_fail_count, lock_until=:lock_until, remark=:remark, "
            "must_change_password=COALESCE(:must_change_password, must_change_password), "
            "modifier=:modifier, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:user_uid");
        q.bindValue(QStringLiteral(":password_hash"), storedPwd);
    } else {
        q.prepare(
            "UPDATE sys_user SET user_id=:user_id, username=:username, full_name=:full_name, "
            "department=:department, expiry_date=:expiry_date, "
            "status=:status, pwd_fail_count=:pwd_fail_count, lock_until=:lock_until, remark=:remark, "
            "must_change_password=COALESCE(:must_change_password, must_change_password), "
            "modifier=:modifier, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:user_uid");
    }
    q.bindValue(":user_id", userData.value("user_id"));
    q.bindValue(":username", userData.value("username"));
    q.bindValue(":full_name", userData.value("full_name"));
    q.bindValue(":department", userData.value("department"));
    q.bindValue(":expiry_date", userData.value("expiry_date"));
    q.bindValue(":status", userData.value("status"));
    q.bindValue(":pwd_fail_count", userData.value("pwd_fail_count"));
    q.bindValue(":lock_until", userData.value("lock_until"));
    q.bindValue(":remark", userData.value("remark"));
    if (userData.contains(QStringLiteral("must_change_password")))
        q.bindValue(QStringLiteral(":must_change_password"), userData.value(QStringLiteral("must_change_password")));
    else
        q.bindValue(QStringLiteral(":must_change_password"), QVariant());
    q.bindValue(":modifier", userData.value("modifier"));
    q.bindValue(":user_uid", userUid);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to update sys_user:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("更新用户"), QStringLiteral("成功"),
        QStringLiteral("user_uid=%1;username=%2").arg(userUid).arg(userData.value(QStringLiteral("username")).toString()),
        QString());
    return true;
}

bool DatabaseManager::softDeleteUser(qint64 userUid)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    const QJsonObject u = getUserById(userUid);
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_user SET is_deleted=1, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:uid");
    q.bindValue(":uid", userUid);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to soft delete sys_user:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("删除用户"), QStringLiteral("成功"),
        QStringLiteral("username=%1").arg(u.value(QStringLiteral("username")).toString()), QString());
    return true;
}

QJsonObject DatabaseManager::getUserById(qint64 userUid) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_user WHERE user_uid=:uid");
    q.bindValue(":uid", userUid);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonObject DatabaseManager::getUserByUsername(const QString& username) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_user WHERE username=:username AND is_deleted=0");
    q.bindValue(":username", username);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

bool DatabaseManager::verifyLogin(const QString& username, const QString& password) const
{
    if (!isDatabaseOpen())
        return false;
    const QString u = username.trimmed();
    if (u.isEmpty() || password.isEmpty())
        return false;

    const QJsonObject user = getUserByUsername(u);
    if (user.isEmpty())
        return false;
    if (user.value(QStringLiteral("status")).toString() != QLatin1String("enabled"))
        return false;

    const QString stored = user.value(QStringLiteral("password_hash")).toString();
    return PasswordHasher::verifyPassword(stored, password);
}

QJsonArray DatabaseManager::listUsers(bool includeDeleted) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QString sql = "SELECT * FROM sys_user";
    if (!includeDeleted) sql += " WHERE is_deleted=0";
    sql += " ORDER BY user_uid ASC";
    QSqlQuery q(sqlDatabase());
    if (!q.exec(sql)) return arr;
    return queryToJsonArray(q);
}

QJsonArray DatabaseManager::listUsersWithRole(bool includeDeleted) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QString sql =
        "SELECT u.user_uid, u.user_id, u.username, u.full_name, u.department, u.expiry_date, u.status, "
        "u.gmt_created, u.remark, "
        "(SELECT r.role_name FROM sys_user_role ur JOIN sys_role r ON ur.role_id = r.role_id AND r.is_deleted = 0 "
        "WHERE ur.user_uid = u.user_uid AND ur.is_deleted = 0 LIMIT 1) AS role_name "
        "FROM sys_user u";
    if (!includeDeleted) sql += " WHERE u.is_deleted=0";
    sql += " ORDER BY u.user_uid ASC";
    QSqlQuery q(sqlDatabase());
    if (!q.exec(sql)) return arr;
    return queryToJsonArray(q);
}

// === sys_dept ===

qint64 DatabaseManager::createDept(const QVariantMap& deptData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return -1;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_dept (dept_name, parent_id, description, is_deleted, creator, modifier) "
        "VALUES (:dept_name, :parent_id, :description, :is_deleted, :creator, :modifier)");
    q.bindValue(":dept_name", deptData.value("dept_name"));
    q.bindValue(":parent_id", deptData.value("parent_id", 0));
    q.bindValue(":description", deptData.value("description"));
    q.bindValue(":is_deleted", deptData.value("is_deleted", 0));
    q.bindValue(":creator", deptData.value("creator"));
    q.bindValue(":modifier", deptData.value("modifier"));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to create sys_dept:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return -1;
    }
    return q.lastInsertId().toLongLong();
}

bool DatabaseManager::updateDept(qint64 deptId, const QVariantMap& deptData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "UPDATE sys_dept SET dept_name=:dept_name, parent_id=:parent_id, description=:description, "
        "modifier=:modifier, gmt_modified=CURRENT_TIMESTAMP WHERE dept_id=:dept_id");
    q.bindValue(":dept_name", deptData.value("dept_name"));
    q.bindValue(":parent_id", deptData.value("parent_id", 0));
    q.bindValue(":description", deptData.value("description"));
    q.bindValue(":modifier", deptData.value("modifier"));
    q.bindValue(":dept_id", deptId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to update sys_dept:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return false;
    }
    return true;
}

bool DatabaseManager::softDeleteDept(qint64 deptId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_dept SET is_deleted=1, gmt_modified=CURRENT_TIMESTAMP WHERE dept_id=:did");
    q.bindValue(":did", deptId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to soft delete sys_dept:", qPrintable(q.lastError().text()));
        return false;
    }
    return true;
}

QJsonObject DatabaseManager::getDeptById(qint64 deptId) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_dept WHERE dept_id=:did");
    q.bindValue(":did", deptId);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonArray DatabaseManager::listDepts(bool includeDeleted) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QString sql = "SELECT * FROM sys_dept";
    if (!includeDeleted) sql += " WHERE is_deleted=0";
    sql += " ORDER BY dept_id ASC";
    QSqlQuery q(sqlDatabase());
    if (!q.exec(sql)) return arr;
    return queryToJsonArray(q);
}

// === sys_role ===

qint64 DatabaseManager::createRole(const QVariantMap& roleData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return -1;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_role (role_name, is_default, description, is_deleted, creator, modifier) "
        "VALUES (:role_name, :is_default, :description, :is_deleted, :creator, :modifier)");
    q.bindValue(":role_name", roleData.value("role_name"));
    q.bindValue(":is_default", roleData.value("is_default", 0));
    q.bindValue(":description", roleData.value("description"));
    q.bindValue(":is_deleted", roleData.value("is_deleted", 0));
    q.bindValue(":creator", roleData.value("creator"));
    q.bindValue(":modifier", roleData.value("modifier"));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to create sys_role:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return -1;
    }
    const qint64 rid = q.lastInsertId().toLongLong();
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("创建角色"), QStringLiteral("成功"),
        QStringLiteral("role_id=%1;name=%2").arg(rid).arg(roleData.value(QStringLiteral("role_name")).toString()), QString());
    return rid;
}

bool DatabaseManager::updateRole(qint64 roleId, const QVariantMap& roleData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "UPDATE sys_role SET role_name=:role_name, is_default=:is_default, description=:description, "
        "modifier=:modifier, gmt_modified=CURRENT_TIMESTAMP WHERE role_id=:role_id");
    q.bindValue(":role_name", roleData.value("role_name"));
    q.bindValue(":is_default", roleData.value("is_default"));
    q.bindValue(":description", roleData.value("description"));
    q.bindValue(":modifier", roleData.value("modifier"));
    q.bindValue(":role_id", roleId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to update sys_role:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("更新角色"), QStringLiteral("成功"),
        QStringLiteral("role_id=%1;name=%2").arg(roleId).arg(roleData.value(QStringLiteral("role_name")).toString()), QString());
    return true;
}

bool DatabaseManager::softDeleteRole(qint64 roleId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    const QJsonObject r = getRoleById(roleId);
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_role SET is_deleted=1, gmt_modified=CURRENT_TIMESTAMP WHERE role_id=:rid");
    q.bindValue(":rid", roleId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to soft delete sys_role:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("删除角色"), QStringLiteral("成功"),
        QStringLiteral("role_id=%1;name=%2").arg(roleId).arg(r.value(QStringLiteral("role_name")).toString()), QString());
    return true;
}

QJsonObject DatabaseManager::getRoleById(qint64 roleId) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_role WHERE role_id=:rid");
    q.bindValue(":rid", roleId);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonArray DatabaseManager::listRoles(bool includeDeleted) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QString sql = "SELECT * FROM sys_role";
    if (!includeDeleted) sql += " WHERE is_deleted=0";
    sql += " ORDER BY role_id ASC";
    QSqlQuery q(sqlDatabase());
    if (!q.exec(sql)) return arr;
    return queryToJsonArray(q);
}

// === sys_function ===

qint64 DatabaseManager::createFunction(const QVariantMap& funcData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return -1;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_function (func_name, func_key, module_name, parent_id, remark, is_deleted, creator, modifier) "
        "VALUES (:func_name, :func_key, :module_name, :parent_id, :remark, :is_deleted, :creator, :modifier)");
    q.bindValue(":func_name", funcData.value("func_name"));
    q.bindValue(":func_key", funcData.value("func_key"));
    q.bindValue(":module_name", funcData.value("module_name"));
    q.bindValue(":parent_id", funcData.value("parent_id", 0));
    q.bindValue(":remark", funcData.value("remark"));
    q.bindValue(":is_deleted", funcData.value("is_deleted", 0));
    q.bindValue(":creator", funcData.value("creator"));
    q.bindValue(":modifier", funcData.value("modifier"));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to create sys_function:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return -1;
    }
    const qint64 fid = q.lastInsertId().toLongLong();
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("创建功能"), QStringLiteral("成功"),
        QStringLiteral("func_id=%1;key=%2").arg(fid).arg(funcData.value(QStringLiteral("func_key")).toString()), QString());
    return fid;
}

bool DatabaseManager::updateFunction(qint64 funcId, const QVariantMap& funcData)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "UPDATE sys_function SET func_name=:func_name, func_key=:func_key, module_name=:module_name, "
        "parent_id=:parent_id, remark=:remark, modifier=:modifier, gmt_modified=CURRENT_TIMESTAMP "
        "WHERE func_id=:func_id");
    q.bindValue(":func_name", funcData.value("func_name"));
    q.bindValue(":func_key", funcData.value("func_key"));
    q.bindValue(":module_name", funcData.value("module_name"));
    q.bindValue(":parent_id", funcData.value("parent_id", 0));
    q.bindValue(":remark", funcData.value("remark"));
    q.bindValue(":modifier", funcData.value("modifier"));
    q.bindValue(":func_id", funcId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to update sys_function:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("更新功能"), QStringLiteral("成功"),
        QStringLiteral("func_id=%1;key=%2").arg(funcId).arg(funcData.value(QStringLiteral("func_key")).toString()), QString());
    return true;
}

bool DatabaseManager::softDeleteFunction(qint64 funcId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    const QJsonObject f = getFunctionById(funcId);
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_function SET is_deleted=1, gmt_modified=CURRENT_TIMESTAMP WHERE func_id=:fid");
    q.bindValue(":fid", funcId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to soft delete sys_function:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("删除功能"), QStringLiteral("成功"),
        QStringLiteral("func_id=%1;key=%2").arg(funcId).arg(f.value(QStringLiteral("func_key")).toString()), QString());
    return true;
}

QJsonObject DatabaseManager::getFunctionById(qint64 funcId) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_function WHERE func_id=:fid");
    q.bindValue(":fid", funcId);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonObject DatabaseManager::getFunctionByKey(const QString& funcKey) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_function WHERE func_key=:k AND is_deleted=0");
    q.bindValue(":k", funcKey);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonArray DatabaseManager::listFunctions(qint64 parentId, const QString& moduleName, bool includeDeleted) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QString sql = "SELECT * FROM sys_function";
    QStringList conditions;
    if (!includeDeleted) {
        conditions << "is_deleted=0";
    }
    if (parentId >= 0) {
        conditions << "parent_id=:parent_id";
    }
    if (!moduleName.isEmpty()) {
        conditions << "module_name=:module_name";
    }
    if (!conditions.isEmpty()) {
        sql += " WHERE " + conditions.join(" AND ");
    }
    sql += " ORDER BY func_id ASC";
    QSqlQuery q(sqlDatabase());
    q.prepare(sql);
    if (parentId >= 0) {
        q.bindValue(":parent_id", parentId);
    }
    if (!moduleName.isEmpty()) {
        q.bindValue(":module_name", moduleName);
    }
    if (!q.exec()) return arr;
    return queryToJsonArray(q);
}

// === sys_user_role ===

bool DatabaseManager::addUserRole(qint64 userUid, qint64 roleId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT OR IGNORE INTO sys_user_role (user_uid, role_id, is_deleted, creator) "
        "VALUES (:uid, :rid, 0, :creator)");
    q.bindValue(":uid", userUid);
    q.bindValue(":rid", roleId);
    q.bindValue(":creator", QStringLiteral("system"));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to add sys_user_role:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("分配用户角色"), QStringLiteral("成功"),
        QStringLiteral("user_uid=%1;role_id=%2").arg(userUid).arg(roleId), QString());
    return true;
}

bool DatabaseManager::removeUserRole(qint64 userUid, qint64 roleId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "UPDATE sys_user_role SET is_deleted=1, gmt_modified=CURRENT_TIMESTAMP "
        "WHERE user_uid=:uid AND role_id=:rid");
    q.bindValue(":uid", userUid);
    q.bindValue(":rid", roleId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to remove sys_user_role:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("移除用户角色"), QStringLiteral("成功"),
        QStringLiteral("user_uid=%1;role_id=%2").arg(userUid).arg(roleId), QString());
    return true;
}

bool DatabaseManager::replaceUserRoles(qint64 userUid, const QVariantList& roleIds)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlDatabase db = sqlDatabase();
    db.transaction();
    QSqlQuery q(db);
    q.prepare("DELETE FROM sys_user_role WHERE user_uid = :uid");
    q.bindValue(":uid", userUid);
    if (!q.exec()) {
        db.rollback();
        return false;
    }
    q.prepare(
        "INSERT INTO sys_user_role (user_uid, role_id, is_deleted, creator, modifier) "
        "VALUES (:uid, :rid, 0, :c, :c)");
    QStringList ridParts;
    for (const QVariant& rv : roleIds) {
        const qint64 rid = rv.toLongLong();
        if (rid <= 0)
            continue;
        q.bindValue(":uid", userUid);
        q.bindValue(":rid", rid);
        q.bindValue(":c", QStringLiteral("system"));
        if (!q.exec()) {
            db.rollback();
            return false;
        }
        ridParts.append(QString::number(rid));
    }
    db.commit();
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("设置用户角色"), QStringLiteral("成功"),
        QStringLiteral("user_uid=%1;role_ids=%2").arg(userUid).arg(ridParts.join(QLatin1Char(','))), QString());
    return true;
}

QJsonArray DatabaseManager::listUserRoles(qint64 userUid) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "SELECT ur.*, r.role_name, r.description FROM sys_user_role ur "
        "JOIN sys_role r ON ur.role_id = r.role_id "
        "WHERE ur.user_uid=:uid AND ur.is_deleted=0 AND r.is_deleted=0");
    q.bindValue(":uid", userUid);
    if (!q.exec()) return arr;
    return queryToJsonArray(q);
}

QJsonArray DatabaseManager::listRoleUsers(qint64 roleId) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "SELECT ur.*, u.username, u.full_name FROM sys_user_role ur "
        "JOIN sys_user u ON ur.user_uid = u.user_uid "
        "WHERE ur.role_id=:rid AND ur.is_deleted=0 AND u.is_deleted=0");
    q.bindValue(":rid", roleId);
    if (!q.exec()) return arr;
    return queryToJsonArray(q);
}

// === sys_role_function ===

QJsonArray DatabaseManager::listRoleFunctions(qint64 roleId) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT func_id FROM sys_role_function WHERE role_id=:rid");
    q.bindValue(":rid", roleId);
    if (!q.exec()) return arr;
    while (q.next()) {
        arr.append(q.value("func_id").toLongLong());
    }
    return arr;
}

bool DatabaseManager::addRoleFunction(qint64 roleId, qint64 funcId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare("INSERT OR IGNORE INTO sys_role_function (role_id, func_id) VALUES (:rid, :fid)");
    q.bindValue(":rid", roleId);
    q.bindValue(":fid", funcId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to add sys_role_function:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("角色授权功能"), QStringLiteral("成功"),
        QStringLiteral("role_id=%1;func_id=%2").arg(roleId).arg(funcId), QString());
    return true;
}

bool DatabaseManager::removeRoleFunction(qint64 roleId, qint64 funcId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare("DELETE FROM sys_role_function WHERE role_id=:rid AND func_id=:fid");
    q.bindValue(":rid", roleId);
    q.bindValue(":fid", funcId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to remove sys_role_function:", qPrintable(q.lastError().text()));
        return false;
    }
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("角色移除功能"), QStringLiteral("成功"),
        QStringLiteral("role_id=%1;func_id=%2").arg(roleId).arg(funcId), QString());
    return true;
}

bool DatabaseManager::setRoleFunctions(qint64 roleId, const QVariantList& funcIds)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlDatabase db = sqlDatabase();
    db.transaction();
    QSqlQuery q(db);
    q.prepare("DELETE FROM sys_role_function WHERE role_id=:rid");
    q.bindValue(":rid", roleId);
    if (!q.exec()) {
        db.rollback();
        return false;
    }
    q.prepare("INSERT INTO sys_role_function (role_id, func_id) VALUES (:rid, :fid)");
    for (int i = 0; i < funcIds.size(); ++i) {
        qint64 fid = funcIds.at(i).toLongLong();
        if (fid <= 0) continue;
        q.bindValue(":rid", roleId);
        q.bindValue(":fid", fid);
        if (!q.exec()) {
            db.rollback();
            return false;
        }
    }
    db.commit();
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("批量设置角色功能"), QStringLiteral("成功"),
        QStringLiteral("role_id=%1;func_count=%2").arg(roleId).arg(funcIds.size()), QString());
    return true;
}

// === sys_security_policies ===

qint64 DatabaseManager::createSecurityPolicy(const QVariantMap& policy)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return -1;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_security_policies (policy_key, policy_value, default_value, is_deleted, creator, modifier) "
        "VALUES (:policy_key, :policy_value, :default_value, :is_deleted, :creator, :modifier)");
    q.bindValue(":policy_key", policy.value("policy_key"));
    q.bindValue(":policy_value", policy.value("policy_value"));
    q.bindValue(":default_value", policy.value("default_value"));
    q.bindValue(":is_deleted", policy.value("is_deleted", 0));
    q.bindValue(":creator", policy.value("creator"));
    q.bindValue(":modifier", policy.value("modifier"));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to create sys_security_policies:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return -1;
    }
    return q.lastInsertId().toLongLong();
}

bool DatabaseManager::updateSecurityPolicy(qint64 policyId, const QVariantMap& policy)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "UPDATE sys_security_policies SET policy_value=:policy_value, "
        "modifier=:modifier, gmt_modified=CURRENT_TIMESTAMP WHERE policy_id=:policy_id");
    q.bindValue(":policy_value", policy.value("policy_value"));
    q.bindValue(":modifier", policy.value("modifier"));
    q.bindValue(":policy_id", policyId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to update sys_security_policies:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return false;
    }
    return true;
}

qint64 DatabaseManager::upsertSecurityPolicy(const QVariantMap& policy)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return -1;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_security_policies (policy_key, policy_value, default_value, is_deleted, creator, modifier) "
        "VALUES (:policy_key, :policy_value, :default_value, :is_deleted, :creator, :modifier) "
        "ON CONFLICT(policy_key) DO UPDATE SET "
        "policy_value=excluded.policy_value, default_value=COALESCE(excluded.default_value, default_value), "
        "modifier=excluded.modifier, is_deleted=excluded.is_deleted, gmt_modified=CURRENT_TIMESTAMP");
    q.bindValue(":policy_key", policy.value("policy_key"));
    q.bindValue(":policy_value", policy.value("policy_value"));
    q.bindValue(":default_value", policy.value("default_value"));
    q.bindValue(":is_deleted", policy.value("is_deleted", 0));
    q.bindValue(":creator", policy.value("creator"));
    q.bindValue(":modifier", policy.value("modifier"));
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to upsert sys_security_policies:", qPrintable(q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return -1;
    }
    return q.lastInsertId().toLongLong();
}

QJsonObject DatabaseManager::getSecurityPolicy(const QString& policyKey) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_security_policies WHERE policy_key=:k AND is_deleted=0");
    q.bindValue(":k", policyKey);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonObject DatabaseManager::getSecurityPolicyById(qint64 policyId) const
{
    QJsonObject obj;
    if (!isDatabaseOpen()) return obj;
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT * FROM sys_security_policies WHERE policy_id=:pid");
    q.bindValue(":pid", policyId);
    if (!q.exec()) return obj;
    return singleRowToJsonObject(q);
}

QJsonArray DatabaseManager::listSecurityPolicies(bool includeDeleted) const
{
    QJsonArray arr;
    if (!isDatabaseOpen()) return arr;
    QString sql = "SELECT * FROM sys_security_policies";
    if (!includeDeleted) sql += " WHERE is_deleted=0";
    sql += " ORDER BY policy_id ASC";
    QSqlQuery q(sqlDatabase());
    if (!q.exec(sql)) return arr;
    return queryToJsonArray(q);
}

bool DatabaseManager::softDeleteSecurityPolicy(qint64 policyId)
{
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_security_policies SET is_deleted=1, gmt_modified=CURRENT_TIMESTAMP WHERE policy_id=:pid");
    q.bindValue(":pid", policyId);
    if (!q.exec()) {
        Logger_ErrorM("system", "SysDatabase", "Failed to soft delete sys_security_policies:", qPrintable(q.lastError().text()));
        return false;
    }
    return true;
}

QJsonArray DatabaseManager::listPermissionGroupsForUser(qint64 userUid) const
{
    QJsonArray out;
    if (!isDatabaseOpen() || userUid <= 0)
        return out;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "SELECT COUNT(*) FROM sys_user_role ur JOIN sys_role r ON ur.role_id = r.role_id "
        "WHERE ur.user_uid = :uid AND ur.is_deleted = 0 AND r.is_deleted = 0 AND r.role_name = :rn");
    q.bindValue(QStringLiteral(":uid"), userUid);
    q.bindValue(QStringLiteral(":rn"), QStringLiteral("管理员"));
    if (q.exec() && q.next() && q.value(0).toInt() > 0) {
        QJsonObject g;
        g.insert(QStringLiteral("name"), QStringLiteral("系统权限"));
        QJsonArray items;
        QJsonObject it;
        it.insert(QStringLiteral("label"), QStringLiteral("管理员拥有全部功能权限"));
        it.insert(QStringLiteral("checked"), true);
        items.append(it);
        g.insert(QStringLiteral("items"), items);
        out.append(g);
        return out;
    }
    q.prepare(
        "SELECT f.module_name, f.func_name FROM sys_user_role ur "
        "JOIN sys_role_function rf ON ur.role_id = rf.role_id "
        "JOIN sys_function f ON rf.func_id = f.func_id "
        "WHERE ur.user_uid = :uid AND ur.is_deleted = 0 AND f.is_deleted = 0 "
        "ORDER BY f.module_name, f.func_name");
    q.bindValue(QStringLiteral(":uid"), userUid);
    if (!q.exec())
        return out;
    QMap<QString, QStringList> byModule;
    while (q.next()) {
        QString mod = q.value(0).toString().trimmed();
        if (mod.isEmpty())
            mod = QStringLiteral("其他");
        byModule[mod].append(q.value(1).toString());
    }
    for (auto it = byModule.begin(); it != byModule.end(); ++it) {
        QJsonObject g;
        g.insert(QStringLiteral("name"), it.key());
        QJsonArray items;
        const QStringList names = it.value();
        for (const QString& fn : names) {
            QJsonObject row;
            row.insert(QStringLiteral("label"), fn);
            row.insert(QStringLiteral("checked"), true);
            items.append(row);
        }
        g.insert(QStringLiteral("items"), items);
        out.append(g);
    }
    return out;
}

QJsonArray DatabaseManager::queryAuditTrail(const QString& dateStart, const QString& dateEnd, const QString& filterUser,
                                            const QString& filterOpKeyword, const QString& searchText, int categoryIndex,
                                            int limit, int offset) const
{
    QJsonArray arr;
    if (!isDatabaseOpen())
        return arr;
    QString sql =
        "SELECT audit_uid, audit_id, op_timestamp, user_info, op_type, op_object, old_value, new_value, "
        "terminal_info, op_result, record_hash FROM sys_audit_trail WHERE is_deleted=0";
    QStringList conds;
    if (!dateStart.isEmpty())
        conds << QStringLiteral("op_timestamp >= :ds");
    if (!dateEnd.isEmpty())
        conds << QStringLiteral("op_timestamp <= :de");
    if (!filterUser.isEmpty())
        conds << QStringLiteral("user_info LIKE :fu");
    if (!filterOpKeyword.isEmpty())
        conds << QStringLiteral("(op_type LIKE :op OR op_object LIKE :op)");
    if (!searchText.isEmpty())
        conds << QStringLiteral("(op_type LIKE :st OR op_object LIKE :st OR IFNULL(new_value,'') LIKE :st OR IFNULL(old_value,'') LIKE :st)");
    if (categoryIndex >= 0 && categoryIndex <= 4) {
        static const char* catSql[] = {
            "(op_type LIKE '%用户%' OR op_type LIKE '%身份%')",
            "(op_type LIKE '%软件%')",
            "(op_type LIKE '%数据%')",
            "(op_type LIKE '%配置%' OR op_type LIKE '%系统配置%')",
            "(op_type LIKE '%仪器%')"
        };
        conds << QString::fromUtf8(catSql[categoryIndex]);
    }
    if (!conds.isEmpty())
        sql += QStringLiteral(" AND ") + conds.join(QStringLiteral(" AND "));
    sql += QStringLiteral(" ORDER BY op_timestamp DESC LIMIT :lim OFFSET :off");
    QSqlQuery q(sqlDatabase());
    q.prepare(sql);
    if (!dateStart.isEmpty())
        q.bindValue(QStringLiteral(":ds"), dateStart + QStringLiteral(" 00:00:00"));
    if (!dateEnd.isEmpty())
        q.bindValue(QStringLiteral(":de"), dateEnd + QStringLiteral(" 23:59:59"));
    if (!filterUser.isEmpty())
        q.bindValue(QStringLiteral(":fu"), QStringLiteral("%") + filterUser + QStringLiteral("%"));
    if (!filterOpKeyword.isEmpty())
        q.bindValue(QStringLiteral(":op"), QStringLiteral("%") + filterOpKeyword + QStringLiteral("%"));
    if (!searchText.isEmpty())
        q.bindValue(QStringLiteral(":st"), QStringLiteral("%") + searchText + QStringLiteral("%"));
    q.bindValue(QStringLiteral(":lim"), qMax(1, qMin(limit, 5000)));
    q.bindValue(QStringLiteral(":off"), qMax(0, offset));
    if (!q.exec())
        return arr;
    return queryToJsonArray(q);
}

bool DatabaseManager::exportAuditTrailToFile(const QString& filePath, const QString& dateStart, const QString& dateEnd,
                                             const QString& filterUser, const QString& filterOpKeyword,
                                             const QString& searchText, int categoryIndex, int maxRows) const
{
    const QJsonArray rows = queryAuditTrail(dateStart, dateEnd, filterUser, filterOpKeyword, searchText, categoryIndex,
                                            qMax(1, qMin(maxRows, 50000)), 0);
    QFile f(filePath);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    QTextStream out(&f);
    out.setEncoding(QStringConverter::Utf8);
    out << "\uFEFF";
    out << "op_timestamp\tuser_info\top_type\top_object\tnew_value\top_result\tterminal_info\n";
    for (const QJsonValue& v : rows) {
        const QJsonObject o = v.toObject();
        out << o.value(QStringLiteral("op_timestamp")).toString() << QLatin1Char('\t')
            << o.value(QStringLiteral("user_info")).toString() << QLatin1Char('\t')
            << o.value(QStringLiteral("op_type")).toString() << QLatin1Char('\t')
            << o.value(QStringLiteral("op_object")).toString() << QLatin1Char('\t')
            << o.value(QStringLiteral("new_value")).toString() << QLatin1Char('\t')
            << o.value(QStringLiteral("op_result")).toString() << QLatin1Char('\t')
            << o.value(QStringLiteral("terminal_info")).toString() << QLatin1Char('\n');
    }
    return true;
}

QString DatabaseManager::getAuditTrailUsernames() const
{
    if (!isDatabaseOpen())
        return QString();
    QSqlQuery q(sqlDatabase());
    if (!q.exec(QStringLiteral("SELECT username FROM sys_user WHERE is_deleted=0 ORDER BY username")))
        return QString();
    QStringList parts;
    while (q.next())
        parts.append(q.value(0).toString());
    return parts.join(QLatin1Char(','));
}
