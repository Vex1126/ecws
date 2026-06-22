#ifndef QT_BASE_DATABASE_MANAGER_H
#define QT_BASE_DATABASE_MANAGER_H

#include "qtbase_export.h"
#include <QObject>
#include <QSqlDatabase>
#include <QVariantMap>
#include <QVariantList>
#include <QJsonObject>
#include <QJsonArray>
#include <memory>
#include <atomic>

class IDatabaseBackend;

namespace bentchtop::modules::audit_log {
class IAuditLogService;
}

namespace bentchtop::modules::system_settings {
class ISystemSettingsService;
}

namespace bentchtop::modules::instrument_control {
class IInstrumentControlService;
}

namespace bentchtop::modules::user_permission {
class IUserPermissionService;
}

class QT_BASE_EXPORT DatabaseManager : public QObject
{
    Q_OBJECT
public:
    explicit DatabaseManager(QObject* parent = nullptr);
    ~DatabaseManager();

    /// SQLite 文件（沿用原有 QML/C++ 调用方式）
    Q_INVOKABLE bool openDatabase(const QString& filePath);
    /// 通用入口：kind 见 DatabaseKind（0=SQLite 已实现；1/2 预留，需在工厂注册后端后可用）；options 见 DatabaseConnectionConfig::fromVariantMap
    Q_INVOKABLE bool connectDatabase(int kind, const QVariantMap& options = QVariantMap());
    Q_INVOKABLE void closeDatabase();
    /// 当前仅支持 SQLite 驱动下的自动建表；其它引擎需自行迁移
    Q_INVOKABLE bool initSchema();

    // sys_user
    Q_INVOKABLE qint64 createUser(const QVariantMap& userData);
    Q_INVOKABLE bool updateUser(qint64 userUid, const QVariantMap& userData);
    Q_INVOKABLE bool softDeleteUser(qint64 userUid);
    Q_INVOKABLE QJsonObject getUserById(qint64 userUid) const;
    Q_INVOKABLE QJsonObject getUserByUsername(const QString& username) const;
    /// 仅校验密码（不建会话、不写日志）；登录请用 authenticate()
    Q_INVOKABLE bool verifyLogin(const QString& username, const QString& password) const;
    /// 登录成功：写登录日志、审计、建立会话；密码为 PBKDF2 或与旧库明文比对后自动升级哈希
    Q_INVOKABLE bool authenticate(const QString& username, const QString& password);
    /// 登出：补全登录日志 logout_time、写审计；logoutType：user / idle / lock
    Q_INVOKABLE void logoutSession(const QString& logoutType);
    Q_INVOKABLE bool changeOwnPassword(const QString& oldPassword, const QString& newPassword);
    /// 需当前用户为「管理员」角色
    Q_INVOKABLE bool adminResetUserPassword(qint64 targetUserUid);
    Q_INVOKABLE bool currentUserHasRole(const QString& roleName) const;
    /// 当前会话是否拥有功能点（func_key，如 nav.user）；「管理员」角色视为拥有全部导航功能点
    Q_INVOKABLE bool currentUserHasFunction(const QString& funcKey) const;
    /// 业务模块写入 sys_audit_trail（op_type 建议含「仪器」等关键字以便审计视图分类筛选）
    Q_INVOKABLE bool recordAuditEvent(const QString& opType, const QString& opObject, const QString& opResult,
                                      const QString& detail = QString());
    /// 将用户角色替换为列表中的角色（先清空再写入，单角色场景传一个 id）
    Q_INVOKABLE bool replaceUserRoles(qint64 userUid, const QVariantList& roleIds);
    /// 用户详情侧栏：按模块分组的已授权功能（非管理员）；管理员返回说明项
    Q_INVOKABLE QJsonArray listPermissionGroupsForUser(qint64 userUid) const;
    /// 审计记录查询（sys_audit_trail），时间倒序；categoryIndex: -1 全部，0 用户/身份 1 软件 2 数据 3 配置 4 仪器
    Q_INVOKABLE QJsonArray queryAuditTrail(const QString& dateStart, const QString& dateEnd, const QString& filterUser,
                                           const QString& filterOpKeyword, const QString& searchText, int categoryIndex,
                                           int limit, int offset) const;
    Q_INVOKABLE bool exportAuditTrailToFile(const QString& filePath, const QString& dateStart, const QString& dateEnd,
                                            const QString& filterUser, const QString& filterOpKeyword,
                                            const QString& searchText, int categoryIndex, int maxRows) const;
    /// 逗号分隔的用户名列表（用于审计筛选下拉），来自 sys_user
    Q_INVOKABLE QString getAuditTrailUsernames() const;
    Q_INVOKABLE QString getLoginSetting(const QString& key) const;

    void setUserPermissionService(bentchtop::modules::user_permission::IUserPermissionService* service);
    void setAuditLogService(bentchtop::modules::audit_log::IAuditLogService* service);
    void setSystemSettingsService(bentchtop::modules::system_settings::ISystemSettingsService* service);
    void setInstrumentControlService(bentchtop::modules::instrument_control::IInstrumentControlService* service);

    Q_PROPERTY(qint64 sessionUserUid READ sessionUserUid NOTIFY sessionChanged)
    Q_PROPERTY(QString sessionUsername READ sessionUsername NOTIFY sessionChanged)
    Q_PROPERTY(bool sessionMustChangePassword READ sessionMustChangePassword NOTIFY sessionChanged)

    qint64 sessionUserUid() const { return m_sessionUserUid; }
    QString sessionUsername() const { return m_sessionUsername; }
    bool sessionMustChangePassword() const { return m_sessionMustChangePassword; }

    Q_INVOKABLE QJsonArray listUsers(bool includeDeleted = false) const;
    Q_INVOKABLE QJsonArray listUsersWithRole(bool includeDeleted = false) const;

    // sys_dept
    Q_INVOKABLE qint64 createDept(const QVariantMap& deptData);
    Q_INVOKABLE bool updateDept(qint64 deptId, const QVariantMap& deptData);
    Q_INVOKABLE bool softDeleteDept(qint64 deptId);
    Q_INVOKABLE QJsonObject getDeptById(qint64 deptId) const;
    Q_INVOKABLE QJsonArray listDepts(bool includeDeleted = false) const;

    // sys_role
    Q_INVOKABLE qint64 createRole(const QVariantMap& roleData);
    Q_INVOKABLE bool updateRole(qint64 roleId, const QVariantMap& roleData);
    Q_INVOKABLE bool softDeleteRole(qint64 roleId);
    Q_INVOKABLE QJsonObject getRoleById(qint64 roleId) const;
    Q_INVOKABLE QJsonArray listRoles(bool includeDeleted = false) const;

    // sys_function
    Q_INVOKABLE qint64 createFunction(const QVariantMap& funcData);
    Q_INVOKABLE bool updateFunction(qint64 funcId, const QVariantMap& funcData);
    Q_INVOKABLE bool softDeleteFunction(qint64 funcId);
    Q_INVOKABLE QJsonObject getFunctionById(qint64 funcId) const;
    Q_INVOKABLE QJsonObject getFunctionByKey(const QString& funcKey) const;
    Q_INVOKABLE QJsonArray listFunctions(qint64 parentId = -1, const QString& moduleName = QString(), bool includeDeleted = false) const;

    // sys_user_role
    Q_INVOKABLE bool addUserRole(qint64 userUid, qint64 roleId);
    Q_INVOKABLE bool removeUserRole(qint64 userUid, qint64 roleId);
    Q_INVOKABLE QJsonArray listUserRoles(qint64 userUid) const;
    Q_INVOKABLE QJsonArray listRoleUsers(qint64 roleId) const;

    // sys_role_function
    Q_INVOKABLE QJsonArray listRoleFunctions(qint64 roleId) const;
    Q_INVOKABLE bool addRoleFunction(qint64 roleId, qint64 funcId);
    Q_INVOKABLE bool removeRoleFunction(qint64 roleId, qint64 funcId);
    Q_INVOKABLE bool setRoleFunctions(qint64 roleId, const QVariantList& funcIds);

    // sys_security_policies
    Q_INVOKABLE qint64 createSecurityPolicy(const QVariantMap& policy);
    Q_INVOKABLE bool updateSecurityPolicy(qint64 policyId, const QVariantMap& policy);
    Q_INVOKABLE qint64 upsertSecurityPolicy(const QVariantMap& policy);
    Q_INVOKABLE QJsonObject getSecurityPolicy(const QString& policyKey) const;
    Q_INVOKABLE QJsonObject getSecurityPolicyById(qint64 policyId) const;
    Q_INVOKABLE QJsonArray listSecurityPolicies(bool includeDeleted = false) const;
    Q_INVOKABLE bool softDeleteSecurityPolicy(qint64 policyId);

    // setting_* (default=只读, usr=可写; 查询优先usr,无则default)
    Q_INVOKABLE QString getSetting(const QString& key) const;
    Q_INVOKABLE bool setSetting(const QString& key, const QString& value);
    Q_INVOKABLE bool removeSetting(const QString& key);
    Q_INVOKABLE bool removeSettingsByModule(const QString& module);
    Q_INVOKABLE QJsonObject getSettingsByModule(const QString& module) const;

    /// EC 首页设备概览（来源：ec_device_info/ec_device_channel，按最近更新时间倒序）
    Q_INVOKABLE QJsonArray queryEcHomeDevices(int limit = 8) const;
    /// EC 全局设置页：当前激活且在线的设备（ec/active_device_serial → 否则取最近在线设备）
    Q_INVOKABLE QVariantMap queryEcActiveDevice() const;
    /// EC 设备管理页：设备列表（来源 ec_device_info / ec_device_channel）
    Q_INVOKABLE QVariantList queryEcManagementDevices() const;
    Q_INVOKABLE bool deleteEcDevice(const QString &deviceSerial);
    Q_INVOKABLE bool setEcActiveDeviceSerial(const QString &deviceSerial);
    /// 添加设备弹窗：扫描局域网在线设备（mock；独占模式，忙时直接返回 busy）
    Q_INVOKABLE QVariantMap scanEcOnlineDevicesForAddDialog();

    /// 优先级：DB `log.log_path` 非空 → LoggerDll 当前目录 → \<appDir\>/logs
    Q_PROPERTY(QString resolvedLogDirectoryPath READ resolvedLogDirectoryPath NOTIFY resolvedLogDirectoryPathChanged)
    QString resolvedLogDirectoryPath() const;
    /// 从数据库读取 `log.log_path` 并应用到 LoggerDll；可选写回 config/logger.conf
    Q_INVOKABLE bool applyLogDirectoryFromDatabase(bool persistToConfigFile);

signals:
    void errorOccurred(const QString& error);
    void resolvedLogDirectoryPathChanged();
    void sessionChanged();

private:
    QSqlDatabase sqlDatabase() const;
    bool isDatabaseOpen() const;

    bool appendAuditRecord(const QString& opType, const QString& opObject, const QString& opResult, const QString& detail,
                           const QString& actorUsername = QString());
    qint64 appendLoginLogRow(const QString& username, bool success, const QString& failReason);
    void updateLoginLogLogout(qint64 logUid, const QString& logoutType);
    void clearSession();
    void upgradePasswordHash(qint64 userUid, const QString& plainPassword);
    bool useL1Auth() const;
    bool useL1Audit() const;
    bool useL1Settings() const;
    bool useL1Device() const;

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    void emitStrictL1Unavailable(const QString& serviceName) const;
#endif

    bentchtop::modules::user_permission::IUserPermissionService* m_userPermission = nullptr;
    bentchtop::modules::audit_log::IAuditLogService* m_auditLog = nullptr;
    bentchtop::modules::system_settings::ISystemSettingsService* m_systemSettings = nullptr;
    bentchtop::modules::instrument_control::IInstrumentControlService* m_instrumentControl = nullptr;

    qint64 m_sessionUserUid = 0;
    QString m_sessionUsername;
    bool m_sessionMustChangePassword = false;
    qint64 m_currentSessionLogUid = 0;

    std::unique_ptr<IDatabaseBackend> m_backend;
    std::atomic<bool> m_ecOnlineDeviceScanBusy { false };
};

#endif // QT_BASE_DATABASE_MANAGER_H
