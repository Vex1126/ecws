#ifndef EC_HOST_SHELL_BACKENDS_H
#define EC_HOST_SHELL_BACKENDS_H

#include "qtbase_export.h"
#include <QObject>
#include <memory>

class QQmlContext;
class DatabaseManager;
class BentchtopShellServices;

class UserBackend;
class UserManagementBackend;
class AuditBackend;
class SystemLogBackend;
class SystemSettingsBackend;

namespace bentchtop::core::logging {
struct LoggingPolicy;
}

namespace ec_host::shell {

/// Bentchtop L1 QML backends for user/settings/audit/system-log pages (aligned with UVStation).
class QT_BASE_EXPORT EcHostShellBackends : public QObject
{
    Q_OBJECT

public:
    explicit EcHostShellBackends(QObject* parent = nullptr);
    ~EcHostShellBackends() override;

    bool initialize(BentchtopShellServices* services,
                    DatabaseManager* databaseManager,
                    const QString& configRoot);

    void registerContextProperties(QQmlContext* context) const;

    UserBackend* userBackend() const { return m_userBackend.get(); }
    UserManagementBackend* userMgmtBackend() const { return m_userMgmtBackend.get(); }
    AuditBackend* auditBackend() const { return m_auditBackend.get(); }
    SystemLogBackend* systemLogBackend() const { return m_systemLogBackend.get(); }
    SystemSettingsBackend* systemSettingsBackend() const { return m_systemSettingsBackend.get(); }

    bool isActive() const { return m_active; }
    bool hasFullAccess() const;
    bool hasPermissionForFunctionKey(const QString& functionKey) const;

private slots:
    void onShellUserPermissionsChanged();
    void onShellUserLoggedOut();
    void onShellSettingsSaved();

private:
    void applyLoggingPolicy();
    void syncSettingsAccess();
    void applyLoginSettingsToPermissionService();

    std::unique_ptr<UserBackend> m_userBackend;
    std::unique_ptr<UserManagementBackend> m_userMgmtBackend;
    std::unique_ptr<AuditBackend> m_auditBackend;
    std::unique_ptr<SystemLogBackend> m_systemLogBackend;
    std::unique_ptr<SystemSettingsBackend> m_systemSettingsBackend;
    BentchtopShellServices* m_services = nullptr;
    DatabaseManager* m_databaseManager = nullptr;
    std::unique_ptr<bentchtop::core::logging::LoggingPolicy> m_loggingPolicy;
    QString m_configRoot;
    bool m_active = false;
    bool m_loggingHandlerInstalled = false;
};

} // namespace ec_host::shell

#endif
