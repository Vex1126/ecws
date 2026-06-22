#include "DatabaseManager.h"
#include "PasswordHasher.h"
#include "LoggerDll.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QDateTime>
#include <QCryptographicHash>
#include <QUuid>

void DatabaseManager::clearSession()
{
    m_sessionUserUid = 0;
    m_sessionUsername.clear();
    m_sessionMustChangePassword = false;
    m_currentSessionLogUid = 0;
}

bool DatabaseManager::appendAuditRecord(const QString& opType, const QString& opObject, const QString& opResult, const QString& detail,
                                        const QString& actorUsername)
{
    if (!isDatabaseOpen())
        return false;
    const QString userInfo = actorUsername.isEmpty() ? (m_sessionUsername.isEmpty() ? QStringLiteral("系统") : m_sessionUsername) : actorUsername;

    const QString auditId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString ts = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
    const QString hashInput = auditId + QLatin1Char('|') + ts + QLatin1Char('|') + userInfo + QLatin1Char('|') + opType + QLatin1Char('|') + opObject
        + QLatin1Char('|') + opResult + QLatin1Char('|') + detail;
    const QString recordHash = QString::fromLatin1(QCryptographicHash::hash(hashInput.toUtf8(), QCryptographicHash::Sha256).toHex());

    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_audit_trail (audit_id, op_timestamp, user_info, op_type, op_object, old_value, new_value, terminal_info, op_result, "
        "record_hash, is_deleted, creator, modifier) "
        "VALUES (:audit_id, :op_timestamp, :user_info, :op_type, :op_object, :old_value, :new_value, :terminal_info, :op_result, :record_hash, "
        "0, :creator, :modifier)");
    q.bindValue(QStringLiteral(":audit_id"), auditId);
    q.bindValue(QStringLiteral(":op_timestamp"), ts);
    q.bindValue(QStringLiteral(":user_info"), userInfo);
    q.bindValue(QStringLiteral(":op_type"), opType);
    q.bindValue(QStringLiteral(":op_object"), opObject);
    q.bindValue(QStringLiteral(":old_value"), QVariant());
    q.bindValue(QStringLiteral(":new_value"), detail.isEmpty() ? QVariant() : detail);
    q.bindValue(QStringLiteral(":terminal_info"), QStringLiteral("local"));
    q.bindValue(QStringLiteral(":op_result"), opResult);
    q.bindValue(QStringLiteral(":record_hash"), recordHash);
    q.bindValue(QStringLiteral(":creator"), userInfo);
    q.bindValue(QStringLiteral(":modifier"), userInfo);
    if (!q.exec()) {
        Logger_WarnM("system", "DatabaseManager", "appendAuditRecord failed: %s", qPrintable(q.lastError().text()));
        return false;
    }
    Logger_InfoM("audit", "trail", "%s %s %s %s", qPrintable(opType), qPrintable(opObject), qPrintable(opResult), qPrintable(userInfo));
    return true;
}

qint64 DatabaseManager::appendLoginLogRow(const QString& username, bool success, const QString& failReason)
{
    if (!isDatabaseOpen())
        return -1;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO sys_login_logs (username, login_time, logout_time, login_status, fail_reason, logout_type, is_deleted, creator, modifier) "
        "VALUES (:u, CURRENT_TIMESTAMP, NULL, :status, :fail, NULL, 0, :c, :c)");
    q.bindValue(QStringLiteral(":u"), username);
    q.bindValue(QStringLiteral(":status"), success ? QStringLiteral("成功") : QStringLiteral("失败"));
    q.bindValue(QStringLiteral(":fail"), failReason.isEmpty() ? QVariant() : failReason);
    q.bindValue(QStringLiteral(":c"), QStringLiteral("system"));
    if (!q.exec()) {
        Logger_WarnM("system", "DatabaseManager", "appendLoginLogRow failed: %s", qPrintable(q.lastError().text()));
        return -1;
    }
    return q.lastInsertId().toLongLong();
}

void DatabaseManager::updateLoginLogLogout(qint64 logUid, const QString& logoutType)
{
    if (!isDatabaseOpen() || logUid <= 0)
        return;
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_login_logs SET logout_time=CURRENT_TIMESTAMP, logout_type=:t, gmt_modified=CURRENT_TIMESTAMP WHERE log_uid=:id");
    q.bindValue(QStringLiteral(":t"), logoutType);
    q.bindValue(QStringLiteral(":id"), logUid);
    if (!q.exec())
        Logger_WarnM("system", "DatabaseManager", "updateLoginLogLogout failed: %s", qPrintable(q.lastError().text()));
}

void DatabaseManager::upgradePasswordHash(qint64 userUid, const QString& plainPassword)
{
    if (!isDatabaseOpen() || userUid <= 0)
        return;
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_user SET password_hash=:h, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:uid");
    q.bindValue(QStringLiteral(":h"), PasswordHasher::hashPassword(plainPassword));
    q.bindValue(QStringLiteral(":uid"), userUid);
    if (!q.exec())
        Logger_WarnM("system", "DatabaseManager", "upgradePasswordHash failed: %s", qPrintable(q.lastError().text()));
}

bool DatabaseManager::authenticate(const QString& username, const QString& password)
{
    if (!isDatabaseOpen())
        return false;
    const QString u = username.trimmed();
    if (u.isEmpty() || password.isEmpty()) {
        appendLoginLogRow(u.isEmpty() ? QStringLiteral("(unknown)") : u, false, QStringLiteral("密码为空"));
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("失败"), QStringLiteral("密码为空"), u);
        return false;
    }

    const QJsonObject user = getUserByUsername(u);
    if (user.isEmpty()) {
        appendLoginLogRow(u, false, QStringLiteral("用户不存在"));
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("失败"), QStringLiteral("用户不存在"), u);
        return false;
    }
    if (user.value(QStringLiteral("status")).toString() != QLatin1String("enabled")) {
        appendLoginLogRow(u, false, QStringLiteral("账号已禁用"));
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("失败"), QStringLiteral("账号已禁用"), u);
        return false;
    }

    const QString stored = user.value(QStringLiteral("password_hash")).toString();
    if (!PasswordHasher::verifyPassword(stored, password)) {
        appendLoginLogRow(u, false, QStringLiteral("密码错误"));
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("失败"), QStringLiteral("密码错误"), u);
        Logger_InfoM("system", "auth", "Login failed for %s", qPrintable(u));
        return false;
    }

    const qint64 uid = user.value(QStringLiteral("user_uid")).toVariant().toLongLong();
    if (!PasswordHasher::isModernHash(stored))
        upgradePasswordHash(uid, password);

    m_sessionUserUid = uid;
    m_sessionUsername = u;
    m_sessionMustChangePassword = user.value(QStringLiteral("must_change_password")).toInt() != 0;

    const qint64 logUid = appendLoginLogRow(u, true, QString());
    m_currentSessionLogUid = logUid;

    appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("成功"), QString(), u);
    Logger_InfoM("system", "auth", "Login success %s", qPrintable(u));
    emit sessionChanged();
    return true;
}

void DatabaseManager::logoutSession(const QString& logoutType)
{
    const QString user = m_sessionUsername;
    const qint64 logUid = m_currentSessionLogUid;
    if (logUid > 0)
        updateLoginLogLogout(logUid, logoutType);
    if (!user.isEmpty())
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登出"), QStringLiteral("成功"), logoutType, user);

    Logger_InfoM("system", "auth", "Logout %s user=%s", qPrintable(logoutType), qPrintable(user));
    clearSession();
    emit sessionChanged();
}

bool DatabaseManager::changeOwnPassword(const QString& oldPassword, const QString& newPassword)
{
    if (m_sessionUserUid <= 0 || newPassword.isEmpty())
        return false;
    const QJsonObject user = getUserById(m_sessionUserUid);
    if (user.isEmpty())
        return false;
    const QString stored = user.value(QStringLiteral("password_hash")).toString();
    if (!PasswordHasher::verifyPassword(stored, oldPassword))
        return false;

    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_user SET password_hash=:h, must_change_password=0, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:uid");
    q.bindValue(QStringLiteral(":h"), PasswordHasher::hashPassword(newPassword));
    q.bindValue(QStringLiteral(":uid"), m_sessionUserUid);
    if (!q.exec()) {
        Logger_WarnM("system", "DatabaseManager", "changeOwnPassword failed: %s", qPrintable(q.lastError().text()));
        return false;
    }

    m_sessionMustChangePassword = false;
    appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("修改密码"), QStringLiteral("成功"), QString(), m_sessionUsername);
    emit sessionChanged();
    return true;
}

bool DatabaseManager::currentUserHasRole(const QString& roleName) const
{
    if (m_sessionUserUid <= 0 || roleName.isEmpty())
        return false;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "SELECT COUNT(*) AS c FROM sys_user_role ur "
        "JOIN sys_role r ON ur.role_id = r.role_id "
        "WHERE ur.user_uid = :uid AND ur.is_deleted = 0 AND r.is_deleted = 0 AND r.role_name = :rn");
    q.bindValue(QStringLiteral(":uid"), m_sessionUserUid);
    q.bindValue(QStringLiteral(":rn"), roleName);
    if (!q.exec() || !q.next())
        return false;
    return q.value(0).toInt() > 0;
}

bool DatabaseManager::recordAuditEvent(const QString& opType, const QString& opObject, const QString& opResult,
                                       const QString& detail)
{
    return appendAuditRecord(opType, opObject, opResult, detail, QString());
}

bool DatabaseManager::currentUserHasFunction(const QString& funcKey) const
{
    if (m_sessionUserUid <= 0 || funcKey.isEmpty())
        return false;
    if (currentUserHasRole(QStringLiteral("管理员")))
        return true;
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "SELECT COUNT(*) AS c FROM sys_user_role ur "
        "JOIN sys_role_function rf ON ur.role_id = rf.role_id "
        "JOIN sys_function f ON rf.func_id = f.func_id "
        "WHERE ur.user_uid = :uid AND ur.is_deleted = 0 AND f.is_deleted = 0 AND f.func_key = :fk");
    q.bindValue(QStringLiteral(":uid"), m_sessionUserUid);
    q.bindValue(QStringLiteral(":fk"), funcKey);
    if (!q.exec() || !q.next())
        return false;
    return q.value(0).toInt() > 0;
}

bool DatabaseManager::adminResetUserPassword(qint64 targetUserUid)
{
    if (!currentUserHasFunction(QStringLiteral("nav.user")))
        return false;
    if (targetUserUid <= 0)
        return false;
    const QJsonObject target = getUserById(targetUserUid);
    if (target.isEmpty())
        return false;

    QString defPwd = getLoginSetting(QStringLiteral("default_password"));
    if (defPwd.isEmpty())
        defPwd = QStringLiteral("CHANGEME");

    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_user SET password_hash=:h, must_change_password=1, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:uid");
    q.bindValue(QStringLiteral(":h"), PasswordHasher::hashPassword(defPwd));
    q.bindValue(QStringLiteral(":uid"), targetUserUid);
    if (!q.exec()) {
        Logger_WarnM("system", "DatabaseManager", "adminResetUserPassword failed: %s", qPrintable(q.lastError().text()));
        return false;
    }

    const QString tname = target.value(QStringLiteral("username")).toString();
    appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("管理员重置密码"), QStringLiteral("成功"), tname, m_sessionUsername);
    return true;
}

QString DatabaseManager::getLoginSetting(const QString& key) const
{
    const QString fullKey = QStringLiteral("login.") + key;
    const QString v = getSetting(fullKey);
    if (!v.isEmpty())
        return v;
    if (key == QStringLiteral("idle_timeout_minutes"))
        return QStringLiteral("10");
    if (key == QStringLiteral("default_password"))
        return QStringLiteral("CHANGEME");
    return QString();
}
