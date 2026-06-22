#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "bentchtop/EcHostSettingsKeyMap.h"
#endif

#include "DatabaseManager.h"
#include "PasswordHasher.h"
#include "LoggerDll.h"
#include "bentchtop/EcHostFuncKeyMap.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "audit_log/AuditRecord.h"
#include "audit_log/IAuditLogService.h"
#include "user_permission/IUserPermissionService.h"
#include "user_permission/UserPermissionTypes.h"
#endif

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
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Audit()) {
        const QString userInfo = actorUsername.isEmpty()
            ? (m_sessionUsername.isEmpty() ? QStringLiteral("系统") : m_sessionUsername)
            : actorUsername;
        bentchtop::modules::audit_log::AuditRecord record;
        record.timestamp = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
        record.eventName = opType;
        record.description = detail.isEmpty() ? opObject : detail;
        record.actionType = opResult;
        record.username = userInfo;
        record.objectType = opObject;
        record.objectName = opObject;
        record.category = QStringLiteral("general");
        if (m_auditLog->append(record) >= 0) {
            Logger_InfoM("audit", "trail", "%s %s %s %s", qPrintable(opType), qPrintable(opObject),
                         qPrintable(opResult), qPrintable(userInfo));
            return true;
        }
        return false;
    }
    emitStrictL1Unavailable(QStringLiteral("AuditLog"));
    return false;
#else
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
#endif
}

qint64 DatabaseManager::appendLoginLogRow(const QString& username, bool success, const QString& failReason)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (useL1Auth()) {
        Q_UNUSED(failReason);
        return success ? 1 : -1;
    }
    emitStrictL1Unavailable(QStringLiteral("UserPermission"));
    return -1;
#else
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
#endif
}

void DatabaseManager::updateLoginLogLogout(qint64 logUid, const QString& logoutType)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    Q_UNUSED(logUid);
    Q_UNUSED(logoutType);
    return;
#else
    if (!isDatabaseOpen() || logUid <= 0)
        return;
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_login_logs SET logout_time=CURRENT_TIMESTAMP, logout_type=:t, gmt_modified=CURRENT_TIMESTAMP WHERE log_uid=:id");
    q.bindValue(QStringLiteral(":t"), logoutType);
    q.bindValue(QStringLiteral(":id"), logUid);
    if (!q.exec())
        Logger_WarnM("system", "DatabaseManager", "updateLoginLogLogout failed: %s", qPrintable(q.lastError().text()));
#endif
}

void DatabaseManager::upgradePasswordHash(qint64 userUid, const QString& plainPassword)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    Q_UNUSED(userUid);
    Q_UNUSED(plainPassword);
    return;
#else
    if (!isDatabaseOpen() || userUid <= 0)
        return;
    QSqlQuery q(sqlDatabase());
    q.prepare("UPDATE sys_user SET password_hash=:h, gmt_modified=CURRENT_TIMESTAMP WHERE user_uid=:uid");
    q.bindValue(QStringLiteral(":h"), PasswordHasher::hashPassword(plainPassword));
    q.bindValue(QStringLiteral(":uid"), userUid);
    if (!q.exec())
        Logger_WarnM("system", "DatabaseManager", "upgradePasswordHash failed: %s", qPrintable(q.lastError().text()));
#endif
}

bool DatabaseManager::authenticate(const QString& username, const QString& password)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Auth()) {
        emitStrictL1Unavailable(QStringLiteral("UserPermission"));
        return false;
    }
    const bentchtop::modules::user_permission::AuthResult result =
        m_userPermission->authenticate(username, password);
    if (!result.success) {
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("失败"),
            result.errorMessage, username.trimmed());
        appendLoginLogRow(username.trimmed(), false, result.errorMessage);
        return false;
    }
    m_sessionUserUid = result.userId;
    m_sessionUsername = result.username;
    const QVariantMap details = m_userPermission->userDetails(result.userId);
    const QString lastLogin = details.value(QStringLiteral("lastLogin")).toString().trimmed();
    const QString forceChange = getSetting(QStringLiteral("login.force_change_on_first"));
    const bool forceOnFirst =
        forceChange == QStringLiteral("1")
        || forceChange.compare(QStringLiteral("true"), Qt::CaseInsensitive) == 0;
    m_sessionMustChangePassword =
        forceOnFirst && (lastLogin.isEmpty() || lastLogin == QStringLiteral("-"));
    m_currentSessionLogUid = appendLoginLogRow(result.username, true, QString());
    appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登录"), QStringLiteral("成功"), QString(),
        result.username);
    Logger_InfoM("system", "auth", "Login success (L1) %s", qPrintable(result.username));
    emit sessionChanged();
    return true;
#else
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
#endif
}

void DatabaseManager::logoutSession(const QString& logoutType)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Auth()) {
        emitStrictL1Unavailable(QStringLiteral("UserPermission"));
        return;
    }
    const QString user = m_sessionUsername;
    if (m_userPermission->isAuthenticated())
        m_userPermission->logout();
    appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登出"), QStringLiteral("成功"), logoutType, user);
    Logger_InfoM("system", "auth", "Logout (L1) %s user=%s", qPrintable(logoutType), qPrintable(user));
    clearSession();
    emit sessionChanged();
#else
    const QString user = m_sessionUsername;
    const qint64 logUid = m_currentSessionLogUid;
    if (logUid > 0)
        updateLoginLogLogout(logUid, logoutType);
    if (!user.isEmpty())
        appendAuditRecord(QStringLiteral("身份验证"), QStringLiteral("登出"), QStringLiteral("成功"), logoutType, user);

    Logger_InfoM("system", "auth", "Logout %s user=%s", qPrintable(logoutType), qPrintable(user));
    clearSession();
    emit sessionChanged();
#endif
}

bool DatabaseManager::changeOwnPassword(const QString& oldPassword, const QString& newPassword)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Auth()) {
        emitStrictL1Unavailable(QStringLiteral("UserPermission"));
        return false;
    }
    QString errorMessage;
    if (!m_userPermission->changeOwnPassword(oldPassword, newPassword, errorMessage))
        return false;
    m_sessionMustChangePassword = false;
    emit sessionChanged();
    return true;
#else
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
#endif
}

bool DatabaseManager::currentUserHasRole(const QString& roleName) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Auth())
        return false;
    if (roleName == QStringLiteral("管理员"))
        return m_userPermission->sessionHasFullAccess();
    if (!m_userPermission->isAuthenticated())
        return false;
    const QVariantMap profile = m_userPermission->userDetails(m_userPermission->currentSessionUserId());
    return profile.value(QStringLiteral("role")).toString() == roleName;
#else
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
#endif
}

bool DatabaseManager::recordAuditEvent(const QString& opType, const QString& opObject, const QString& opResult,
                                       const QString& detail)
{
    return appendAuditRecord(opType, opObject, opResult, detail, QString());
}

bool DatabaseManager::currentUserHasFunction(const QString& funcKey) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Auth())
        return false;
    if (!m_userPermission->isAuthenticated())
        return false;
    if (m_userPermission->sessionHasFullAccess())
        return true;
    QString category;
    QString permKey;
    if (ec_host::funcKeyToL1Permission(funcKey, &category, &permKey))
        return m_userPermission->sessionHasPermission(category, permKey);
    return funcKey.startsWith(QStringLiteral("nav.shell."))
        || funcKey.startsWith(QStringLiteral("nav.about"))
        || funcKey == QStringLiteral("nav.shell.home");
#else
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
#endif
}

bool DatabaseManager::adminResetUserPassword(qint64 targetUserUid)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Auth()) {
        emitStrictL1Unavailable(QStringLiteral("UserPermission"));
        return false;
    }
    if (!m_userPermission->sessionHasPermission(QStringLiteral("systemSettings"), QStringLiteral("userManagement")))
        return false;
    QString errorMessage;
    QString defPwd = getLoginSetting(QStringLiteral("default_password"));
    if (defPwd.isEmpty())
        defPwd = QStringLiteral("CHANGEME");
    const bool ok =
        m_userPermission->resetPassword(static_cast<int>(targetUserUid), defPwd, errorMessage);
    if (ok) {
        const QVariantMap target = m_userPermission->userDetails(static_cast<int>(targetUserUid));
        appendAuditRecord(QStringLiteral("用户权限管理"), QStringLiteral("管理员重置密码"),
            QStringLiteral("成功"), target.value(QStringLiteral("username")).toString(), m_sessionUsername);
    }
    return ok;
#else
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
#endif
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
