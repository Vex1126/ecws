#ifndef EC_HOST_L1_BRIDGE_H
#define EC_HOST_L1_BRIDGE_H

#include <QJsonArray>
#include <QJsonObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

struct UserEntry;
struct RoleEntry;

namespace bentchtop::modules::audit_log {
class IAuditLogService;
struct AuditRecord;
}

namespace bentchtop::modules::user_permission {
class IUserPermissionService;
}

namespace ec_host::l1 {

QJsonObject userEntryToLegacyRow(const UserEntry& entry);
QJsonObject userDetailsToLegacyRow(const QVariantMap& details, int userId);
QJsonObject roleEntryToLegacyRow(const RoleEntry& entry);
QJsonObject auditRecordToLegacyRow(const bentchtop::modules::audit_log::AuditRecord& record);

QString roleNameForId(bentchtop::modules::user_permission::IUserPermissionService* service, int roleId);
int roleIdForName(bentchtop::modules::user_permission::IUserPermissionService* service, const QString& roleName);

QVariantMap legacyUserDataToCreateForm(const QVariantMap& userData, const QString& roleName);
QVariantMap legacyUserDataToUpdateForm(const QVariantMap& userData, const QString& roleName);

QJsonArray queryAuditTrailViaL1(
    bentchtop::modules::audit_log::IAuditLogService* auditLog,
    const QString& dateStart,
    const QString& dateEnd,
    const QString& filterUser,
    const QString& filterOpKeyword,
    const QString& searchText,
    int categoryIndex,
    int limit,
    int offset);

QJsonArray permissionCategoriesToLegacyFunctions(
    bentchtop::modules::user_permission::IUserPermissionService* service);

QJsonArray rolePermissionsToLegacyFuncIds(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    const QVariantMap& rolePermissions);

QVariantMap legacyFuncIdsToRolePermissions(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    const QVariantList& funcIds);

QJsonArray effectivePermissionsToLegacyGroups(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    const QVariantMap& effectivePermissions,
    bool isAdminUser);

QVariantMap legacyRoleDataToCreateForm(const QVariantMap& roleData);
QVariantMap legacyRoleDataToUpdateForm(bentchtop::modules::user_permission::IUserPermissionService* service,
                                       int roleId,
                                       const QVariantMap& roleData);
QJsonObject roleDetailsToLegacyRow(bentchtop::modules::user_permission::IUserPermissionService* service,
                                   int roleId);

QJsonObject legacyFunctionRowById(bentchtop::modules::user_permission::IUserPermissionService* service,
                                  int funcId);
QJsonObject legacyFunctionRowByKey(bentchtop::modules::user_permission::IUserPermissionService* service,
                                   const QString& funcKey);

bool mergeLegacyFuncIdIntoRolePermissions(bentchtop::modules::user_permission::IUserPermissionService* service,
                                          int roleId,
                                          int funcId,
                                          bool enabled);

QJsonArray listRoleUsersViaL1(bentchtop::modules::user_permission::IUserPermissionService* service, int roleId);

QString defaultGuestRoleName();

qint64 deptIdFromName(const QString& deptName);
QString deptNameFromId(bentchtop::modules::user_permission::IUserPermissionService* service, qint64 deptId);
QJsonArray listDeptsViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                          bool includeDeleted = false);
QJsonObject getDeptByIdViaL1(bentchtop::modules::user_permission::IUserPermissionService* service, qint64 deptId);
qint64 createDeptViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                       const QVariantMap& deptData,
                       QString& errorMessage);
bool updateDeptViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                     qint64 deptId,
                     const QVariantMap& deptData,
                     QString& errorMessage);
bool softDeleteDeptViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                         qint64 deptId,
                         QString& errorMessage);

} // namespace ec_host::l1

#endif
