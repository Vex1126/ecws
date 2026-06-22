#include "EcHostL1Bridge.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES

#include "audit_log/AuditRecord.h"
#include "audit_log/IAuditLogService.h"
#include "user_permission/IUserPermissionService.h"

#include <entries/UserEntry.h>
#include <entries/RoleEntry.h>

#include <QJsonValue>
#include <QRegularExpression>
#include <QSet>

namespace ec_host::l1 {

namespace {

QString legacyStatusFromL1(const QString& status)
{
    if (status == QStringLiteral("启用"))
        return QStringLiteral("enabled");
    if (status == QStringLiteral("禁用"))
        return QStringLiteral("disabled");
    return status;
}

} // namespace

QJsonObject userEntryToLegacyRow(const UserEntry& entry)
{
    QJsonObject row;
    row.insert(QStringLiteral("user_uid"), entry.id);
    row.insert(QStringLiteral("user_id"), QStringLiteral("USER-%1").arg(entry.id));
    row.insert(QStringLiteral("username"), entry.username);
    row.insert(QStringLiteral("full_name"), entry.name);
    row.insert(QStringLiteral("department"), entry.department);
    row.insert(QStringLiteral("status"), legacyStatusFromL1(entry.status));
    row.insert(QStringLiteral("email"), entry.email);
    row.insert(QStringLiteral("phone"), entry.phone);
    row.insert(QStringLiteral("role_name"), entry.role);
    row.insert(QStringLiteral("gmt_created"), entry.createDate);
    row.insert(QStringLiteral("lastLogin"), entry.lastLogin);
    return row;
}

QJsonObject userDetailsToLegacyRow(const QVariantMap& details, int userId)
{
    QJsonObject row;
    row.insert(QStringLiteral("user_uid"), userId);
    row.insert(QStringLiteral("user_id"), QStringLiteral("USER-%1").arg(userId));
    row.insert(QStringLiteral("username"), details.value(QStringLiteral("username")).toString());
    row.insert(QStringLiteral("full_name"), details.value(QStringLiteral("name")).toString());
    row.insert(QStringLiteral("department"), details.value(QStringLiteral("department")).toString());
    row.insert(QStringLiteral("status"), legacyStatusFromL1(details.value(QStringLiteral("status")).toString()));
    row.insert(QStringLiteral("email"), details.value(QStringLiteral("email")).toString());
    row.insert(QStringLiteral("phone"), details.value(QStringLiteral("phone")).toString());
    row.insert(QStringLiteral("role_name"), details.value(QStringLiteral("role")).toString());
    row.insert(QStringLiteral("gmt_created"), details.value(QStringLiteral("createDate")).toString());
    row.insert(QStringLiteral("lastLogin"), details.value(QStringLiteral("lastLogin")).toString());
    row.insert(QStringLiteral("remark"), QString());
    row.insert(QStringLiteral("expiry_date"), QJsonValue());
    return row;
}

QJsonObject roleEntryToLegacyRow(const RoleEntry& entry)
{
    QJsonObject row;
    row.insert(QStringLiteral("role_id"), entry.id);
    row.insert(QStringLiteral("role_name"), entry.name);
    row.insert(QStringLiteral("description"), entry.description);
    row.insert(QStringLiteral("is_default"), entry.isSystem ? 1 : 0);
    row.insert(QStringLiteral("gmt_created"), entry.createDate);
    return row;
}

QJsonObject auditRecordToLegacyRow(const bentchtop::modules::audit_log::AuditRecord& record)
{
    QJsonObject row;
    row.insert(QStringLiteral("audit_uid"), record.id);
    row.insert(QStringLiteral("audit_id"), QString::number(record.id));
    row.insert(QStringLiteral("op_timestamp"), record.timestamp);
    row.insert(QStringLiteral("user_info"), record.username);
    row.insert(QStringLiteral("op_type"), record.eventName);
    row.insert(QStringLiteral("op_object"), record.objectName.isEmpty() ? record.objectType : record.objectName);
    row.insert(QStringLiteral("old_value"), QJsonValue());
    row.insert(QStringLiteral("new_value"), record.description.isEmpty() ? record.details : record.description);
    row.insert(QStringLiteral("terminal_info"), record.ipAddress.isEmpty() ? QStringLiteral("local") : record.ipAddress);
    row.insert(QStringLiteral("op_result"), record.actionType);
    row.insert(QStringLiteral("record_hash"), QString());
    return row;
}

QString roleNameForId(bentchtop::modules::user_permission::IUserPermissionService* service, int roleId)
{
    if (!service || roleId <= 0)
        return {};
    for (const RoleEntry& role : service->filterRoles(QString(), QString())) {
        if (role.id == roleId)
            return role.name;
    }
    return {};
}

int roleIdForName(bentchtop::modules::user_permission::IUserPermissionService* service, const QString& roleName)
{
    if (!service || roleName.isEmpty())
        return 0;
    for (const RoleEntry& role : service->filterRoles(QString(), QString())) {
        if (role.name == roleName)
            return role.id;
    }
    return 0;
}

QVariantMap legacyUserDataToCreateForm(const QVariantMap& userData, const QString& roleName)
{
    const QString password = userData.value(QStringLiteral("password_hash")).toString();
    return {
        {QStringLiteral("username"), userData.value(QStringLiteral("username"))},
        {QStringLiteral("name"), userData.value(QStringLiteral("full_name"))},
        {QStringLiteral("password"), password},
        {QStringLiteral("confirmPassword"), password},
        {QStringLiteral("role"), roleName},
        {QStringLiteral("department"), userData.value(QStringLiteral("department"))},
        {QStringLiteral("email"), userData.value(QStringLiteral("email"))},
        {QStringLiteral("phone"), userData.value(QStringLiteral("phone"))},
    };
}

QVariantMap legacyUserDataToUpdateForm(const QVariantMap& userData, const QString& roleName)
{
    QVariantMap form{
        {QStringLiteral("name"), userData.value(QStringLiteral("full_name"))},
        {QStringLiteral("role"), roleName},
        {QStringLiteral("department"), userData.value(QStringLiteral("department"))},
        {QStringLiteral("email"), userData.value(QStringLiteral("email"))},
        {QStringLiteral("phone"), userData.value(QStringLiteral("phone"))},
    };
    const QString password = userData.value(QStringLiteral("password_hash")).toString();
    if (!password.isEmpty()) {
        form.insert(QStringLiteral("password"), password);
        form.insert(QStringLiteral("confirmPassword"), password);
    }
    return form;
}

namespace {

bentchtop::modules::audit_log::AuditQueryFilter auditFilterFromLegacyQuery(
    const QString& dateStart,
    const QString& dateEnd,
    const QString& filterUser,
    const QString& filterOpKeyword,
    const QString& searchText,
    int categoryIndex,
    int limit,
    int offset)
{
    bentchtop::modules::audit_log::AuditQueryFilter filter;
    filter.dateFrom = dateStart;
    filter.dateTo = dateEnd;
    filter.username = filterUser;
    filter.limit = limit;
    filter.offset = offset;

    QString keyword = searchText;
    if (keyword.isEmpty() && !filterOpKeyword.isEmpty())
        keyword = filterOpKeyword;

    if (categoryIndex >= 0 && categoryIndex <= 4) {
        static const char* kCategoryHints[] = {
            "用户",
            "软件",
            "数据",
            "配置",
            "仪器",
        };
        const QString hint = QString::fromUtf8(kCategoryHints[categoryIndex]);
        keyword = keyword.isEmpty() ? hint : QStringLiteral("%1 %2").arg(hint, keyword);
    }
    filter.searchKeyword = keyword.trimmed();
    return filter;
}

} // namespace

QJsonArray queryAuditTrailViaL1(
    bentchtop::modules::audit_log::IAuditLogService* auditLog,
    const QString& dateStart,
    const QString& dateEnd,
    const QString& filterUser,
    const QString& filterOpKeyword,
    const QString& searchText,
    int categoryIndex,
    int limit,
    int offset)
{
    QJsonArray arr;
    if (!auditLog)
        return arr;
    const auto filter = auditFilterFromLegacyQuery(
        dateStart, dateEnd, filterUser, filterOpKeyword, searchText, categoryIndex, limit, offset);
    for (const bentchtop::modules::audit_log::AuditRecord& record : auditLog->query(filter))
        arr.append(auditRecordToLegacyRow(record));
    return arr;
}

namespace {

QString roleCodeFromName(const QString& name)
{
    QString code = name;
    code.remove(QRegularExpression(QStringLiteral("[^A-Za-z0-9]")));
    if (code.isEmpty())
        code = QStringLiteral("ROLE");
    return code.left(32).toUpper();
}

struct PermissionCatalogIndex {
    QHash<int, QPair<QString, QString>> funcIdToRef;
    QHash<QString, int> refToFuncId;
};

PermissionCatalogIndex buildPermissionCatalogIndex(
    bentchtop::modules::user_permission::IUserPermissionService* service)
{
    PermissionCatalogIndex index;
    if (!service)
        return index;

    int nextId = 1;
    for (const QVariant& categoryVariant : service->permissionCategories()) {
        const QVariantMap category = categoryVariant.toMap();
        const QString categoryKey = category.value(QStringLiteral("key")).toString();
        const QVariantMap items = category.value(QStringLiteral("items")).toMap();
        for (auto it = items.constBegin(); it != items.constEnd(); ++it) {
            const QString refKey = categoryKey + QLatin1Char('|') + it.key();
            index.funcIdToRef.insert(nextId, qMakePair(categoryKey, it.key()));
            index.refToFuncId.insert(refKey, nextId);
            ++nextId;
        }
    }
    return index;
}

bool permissionEnabled(const QVariantMap& permissions, const QString& categoryKey, const QString& permKey)
{
    return permissions.value(categoryKey).toMap().value(permKey).toBool();
}

} // namespace

QJsonArray permissionCategoriesToLegacyFunctions(
    bentchtop::modules::user_permission::IUserPermissionService* service)
{
    QJsonArray arr;
    if (!service)
        return arr;

    int nextId = 1;
    for (const QVariant& categoryVariant : service->permissionCategories()) {
        const QVariantMap category = categoryVariant.toMap();
        const QString categoryKey = category.value(QStringLiteral("key")).toString();
        const QString categoryTitle = category.value(QStringLiteral("title")).toString();
        const QVariantMap items = category.value(QStringLiteral("items")).toMap();
        for (auto it = items.constBegin(); it != items.constEnd(); ++it) {
            QJsonObject row;
            row.insert(QStringLiteral("func_id"), nextId++);
            row.insert(QStringLiteral("func_key"), categoryKey + QLatin1Char('.') + it.key());
            row.insert(QStringLiteral("func_name"), it.value().toString());
            row.insert(QStringLiteral("module_name"), categoryTitle);
            row.insert(QStringLiteral("parent_id"), 0);
            row.insert(QStringLiteral("is_deleted"), 0);
            arr.append(row);
        }
    }
    return arr;
}

QJsonArray rolePermissionsToLegacyFuncIds(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    const QVariantMap& rolePermissions)
{
    QJsonArray arr;
    const PermissionCatalogIndex index = buildPermissionCatalogIndex(service);
    for (auto it = index.funcIdToRef.constBegin(); it != index.funcIdToRef.constEnd(); ++it) {
        if (permissionEnabled(rolePermissions, it.value().first, it.value().second))
            arr.append(it.key());
    }
    return arr;
}

QVariantMap legacyFuncIdsToRolePermissions(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    const QVariantList& funcIds)
{
    QVariantMap permissions;
    if (!service)
        return permissions;

    QSet<int> selectedIds;
    for (const QVariant& value : funcIds) {
        const int funcId = value.toInt();
        if (funcId > 0)
            selectedIds.insert(funcId);
    }

    const PermissionCatalogIndex index = buildPermissionCatalogIndex(service);
    for (const QVariant& categoryVariant : service->permissionCategories()) {
        const QVariantMap category = categoryVariant.toMap();
        const QString categoryKey = category.value(QStringLiteral("key")).toString();
        const QVariantMap items = category.value(QStringLiteral("items")).toMap();
        QVariantMap categoryValues;
        for (auto it = items.constBegin(); it != items.constEnd(); ++it) {
            const QString refKey = categoryKey + QLatin1Char('|') + it.key();
            const int funcId = index.refToFuncId.value(refKey, 0);
            categoryValues.insert(it.key(), selectedIds.contains(funcId));
        }
        permissions.insert(categoryKey, categoryValues);
    }
    return permissions;
}

QJsonArray effectivePermissionsToLegacyGroups(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    const QVariantMap& effectivePermissions,
    bool isAdminUser)
{
    QJsonArray out;
    if (!service)
        return out;

    if (isAdminUser) {
        QJsonObject group;
        group.insert(QStringLiteral("name"), QStringLiteral("系统权限"));
        QJsonArray items;
        QJsonObject item;
        item.insert(QStringLiteral("label"), QStringLiteral("管理员拥有全部功能权限"));
        item.insert(QStringLiteral("checked"), true);
        items.append(item);
        group.insert(QStringLiteral("items"), items);
        out.append(group);
        return out;
    }

    for (const QVariant& categoryVariant : service->permissionCategories()) {
        const QVariantMap category = categoryVariant.toMap();
        const QString categoryKey = category.value(QStringLiteral("key")).toString();
        const QString categoryTitle = category.value(QStringLiteral("title")).toString();
        const QVariantMap items = category.value(QStringLiteral("items")).toMap();
        const QVariantMap enabledValues = effectivePermissions.value(categoryKey).toMap();

        QJsonArray checkedItems;
        for (auto it = items.constBegin(); it != items.constEnd(); ++it) {
            if (!enabledValues.value(it.key()).toBool())
                continue;
            QJsonObject row;
            row.insert(QStringLiteral("label"), it.value().toString());
            row.insert(QStringLiteral("checked"), true);
            checkedItems.append(row);
        }
        if (checkedItems.isEmpty())
            continue;

        QJsonObject group;
        group.insert(QStringLiteral("name"), categoryTitle);
        group.insert(QStringLiteral("items"), checkedItems);
        out.append(group);
    }
    return out;
}

QVariantMap legacyRoleDataToCreateForm(const QVariantMap& roleData)
{
    const QString name = roleData.value(QStringLiteral("role_name")).toString().trimmed();
    return {
        {QStringLiteral("name"), name},
        {QStringLiteral("code"), roleCodeFromName(name)},
        {QStringLiteral("type"), QStringLiteral("自定义角色")},
        {QStringLiteral("description"), roleData.value(QStringLiteral("description"))},
    };
}

QVariantMap legacyRoleDataToUpdateForm(bentchtop::modules::user_permission::IUserPermissionService* service,
                                       int roleId,
                                       const QVariantMap& roleData)
{
    const QVariantMap details = service ? service->roleDetails(roleId) : QVariantMap{};
    const QString name = roleData.value(QStringLiteral("role_name")).toString().trimmed();
    return {
        {QStringLiteral("name"), name.isEmpty() ? details.value(QStringLiteral("name")) : name},
        {QStringLiteral("code"), details.value(QStringLiteral("code"))},
        {QStringLiteral("type"), details.value(QStringLiteral("type"), QStringLiteral("自定义角色"))},
        {QStringLiteral("description"), roleData.value(QStringLiteral("description"))},
    };
}

QJsonObject roleDetailsToLegacyRow(bentchtop::modules::user_permission::IUserPermissionService* service,
                                   int roleId)
{
    if (!service || roleId <= 0)
        return {};

    const QVariantMap details = service->roleDetails(roleId);
    if (details.isEmpty())
        return {};

    QJsonObject row;
    row.insert(QStringLiteral("role_id"), roleId);
    row.insert(QStringLiteral("role_name"), details.value(QStringLiteral("name")).toString());
    row.insert(QStringLiteral("description"), details.value(QStringLiteral("description")).toString());
    row.insert(QStringLiteral("is_default"), details.value(QStringLiteral("isSystem")).toBool() ? 1 : 0);
    row.insert(QStringLiteral("gmt_created"), details.value(QStringLiteral("createDate")).toString());
    return row;
}

QJsonObject legacyFunctionRowById(bentchtop::modules::user_permission::IUserPermissionService* service, int funcId)
{
    if (!service || funcId <= 0)
        return {};
    for (const QJsonValue& value : permissionCategoriesToLegacyFunctions(service)) {
        const QJsonObject row = value.toObject();
        if (row.value(QStringLiteral("func_id")).toInt() == funcId)
            return row;
    }
    return {};
}

QJsonObject legacyFunctionRowByKey(bentchtop::modules::user_permission::IUserPermissionService* service,
                                   const QString& funcKey)
{
    if (!service || funcKey.trimmed().isEmpty())
        return {};
    const QString key = funcKey.trimmed();
    for (const QJsonValue& value : permissionCategoriesToLegacyFunctions(service)) {
        const QJsonObject row = value.toObject();
        if (row.value(QStringLiteral("func_key")).toString() == key)
            return row;
    }
    return {};
}

bool mergeLegacyFuncIdIntoRolePermissions(
    bentchtop::modules::user_permission::IUserPermissionService* service,
    int roleId,
    int funcId,
    bool enabled)
{
    if (!service || roleId <= 0 || funcId <= 0)
        return false;

    const PermissionCatalogIndex index = buildPermissionCatalogIndex(service);
    const auto refIt = index.funcIdToRef.constFind(funcId);
    if (refIt == index.funcIdToRef.constEnd())
        return false;

    QVariantMap permissions = service->rolePermissions(roleId);
    QVariantMap categoryValues = permissions.value(refIt.value().first).toMap();
    categoryValues.insert(refIt.value().second, enabled);
    permissions.insert(refIt.value().first, categoryValues);
    return service->saveRolePermissions(roleId, permissions);
}

QJsonArray listRoleUsersViaL1(bentchtop::modules::user_permission::IUserPermissionService* service, int roleId)
{
    QJsonArray arr;
    if (!service || roleId <= 0)
        return arr;

    const QString roleName = roleNameForId(service, roleId);
    if (roleName.isEmpty())
        return arr;

    for (const UserEntry& entry : service->filterUsers(QString(), roleName, QString())) {
        QJsonObject row;
        row.insert(QStringLiteral("user_uid"), entry.id);
        row.insert(QStringLiteral("role_id"), roleId);
        row.insert(QStringLiteral("username"), entry.username);
        row.insert(QStringLiteral("full_name"), entry.name);
        row.insert(QStringLiteral("is_deleted"), 0);
        arr.append(row);
    }
    return arr;
}

QString defaultGuestRoleName()
{
    return QStringLiteral("访客");
}

qint64 deptIdFromName(const QString& deptName)
{
    const QString name = deptName.trimmed();
    if (name.isEmpty())
        return 0;
    const qint64 id = static_cast<qint64>(qHash(name) & 0x7FFFFFFFL);
    return id > 0 ? id : 1;
}

QString deptNameFromId(bentchtop::modules::user_permission::IUserPermissionService* service, qint64 deptId)
{
    if (!service || deptId <= 0)
        return {};
    for (const UserEntry& entry : service->filterUsers(QString(), QString(), QString())) {
        const QString dept = entry.department.trimmed();
        if (!dept.isEmpty() && deptIdFromName(dept) == deptId)
            return dept;
    }
    return {};
}

QJsonObject legacyDeptRow(const QString& deptName)
{
    QJsonObject row;
    row.insert(QStringLiteral("dept_id"), deptIdFromName(deptName));
    row.insert(QStringLiteral("dept_name"), deptName);
    row.insert(QStringLiteral("parent_id"), 0);
    row.insert(QStringLiteral("description"), QString());
    row.insert(QStringLiteral("is_deleted"), 0);
    return row;
}

QJsonArray listDeptsViaL1(bentchtop::modules::user_permission::IUserPermissionService* service, bool includeDeleted)
{
    QJsonArray arr;
    if (!service)
        return arr;

    QSet<QString> seen;
    QStringList names;
    for (const UserEntry& entry : service->filterUsers(QString(), QString(), QString())) {
        const QString dept = entry.department.trimmed();
        if (dept.isEmpty()) {
            if (includeDeleted)
                continue;
            continue;
        }
        if (seen.contains(dept))
            continue;
        seen.insert(dept);
        names.append(dept);
    }
    names.sort(Qt::CaseInsensitive);
    for (const QString& name : names)
        arr.append(legacyDeptRow(name));
    return arr;
}

QJsonObject getDeptByIdViaL1(bentchtop::modules::user_permission::IUserPermissionService* service, qint64 deptId)
{
    const QString name = deptNameFromId(service, deptId);
    if (name.isEmpty())
        return {};
    return legacyDeptRow(name);
}

qint64 createDeptViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                       const QVariantMap& deptData,
                       QString& errorMessage)
{
    Q_UNUSED(service);
    Q_UNUSED(errorMessage);
    const QString name = deptData.value(QStringLiteral("dept_name")).toString().trimmed();
    if (name.isEmpty()) {
        errorMessage = QStringLiteral("部门名称不能为空");
        return -1;
    }
    return deptIdFromName(name);
}

bool updateUserDepartmentViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                               int userId,
                               const QString& newDept,
                               QString& errorMessage)
{
    const QVariantMap details = service->userDetails(userId);
    if (details.isEmpty()) {
        errorMessage = QStringLiteral("用户不存在");
        return false;
    }
    QVariantMap userData{
        {QStringLiteral("full_name"), details.value(QStringLiteral("name"))},
        {QStringLiteral("department"), newDept},
        {QStringLiteral("email"), details.value(QStringLiteral("email"))},
        {QStringLiteral("phone"), details.value(QStringLiteral("phone"))},
    };
    return service->updateUser(
        userId,
        legacyUserDataToUpdateForm(userData, details.value(QStringLiteral("role")).toString()),
        errorMessage);
}

bool updateDeptViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                     qint64 deptId,
                     const QVariantMap& deptData,
                     QString& errorMessage)
{
    if (!service || deptId <= 0) {
        errorMessage = QStringLiteral("无效的部门");
        return false;
    }
    const QString oldName = deptNameFromId(service, deptId);
    if (oldName.isEmpty()) {
        errorMessage = QStringLiteral("部门不存在");
        return false;
    }
    const QString newName = deptData.value(QStringLiteral("dept_name")).toString().trimmed();
    if (newName.isEmpty()) {
        errorMessage = QStringLiteral("部门名称不能为空");
        return false;
    }
    if (newName == oldName)
        return true;

    for (const UserEntry& entry : service->filterUsers(QString(), QString(), QString())) {
        if (entry.department.trimmed() != oldName)
            continue;
        if (!updateUserDepartmentViaL1(service, entry.id, newName, errorMessage))
            return false;
    }
    return true;
}

bool softDeleteDeptViaL1(bentchtop::modules::user_permission::IUserPermissionService* service,
                         qint64 deptId,
                         QString& errorMessage)
{
    if (!service || deptId <= 0) {
        errorMessage = QStringLiteral("无效的部门");
        return false;
    }
    const QString deptName = deptNameFromId(service, deptId);
    if (deptName.isEmpty()) {
        errorMessage = QStringLiteral("部门不存在");
        return false;
    }

    for (const UserEntry& entry : service->filterUsers(QString(), QString(), QString())) {
        if (entry.department.trimmed() != deptName)
            continue;
        if (!updateUserDepartmentViaL1(service, entry.id, QString(), errorMessage))
            return false;
    }
    return true;
}

} // namespace ec_host::l1

#endif
