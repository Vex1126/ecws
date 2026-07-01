#ifndef BENTCHTOP_SHELL_SERVICES_H
#define BENTCHTOP_SHELL_SERVICES_H

#include "qtbase_export.h"
#include <QObject>
#include <QSharedPointer>
#include <QString>
#include <memory>

namespace bentchtop::core::module {
class ServiceRegistry;
}

namespace bentchtop::core::logging {
class ILogService;
}

namespace bentchtop::modules::audit_log {
class IAuditLogService;
}

namespace bentchtop::modules::system_log {
class ISystemLogService;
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

/// Bootstraps L1 platform services for ec-host shell (ServiceRegistry + user/audit/system-log).
class QT_BASE_EXPORT BentchtopShellServices : public QObject
{
    Q_OBJECT

public:
    explicit BentchtopShellServices(QObject* parent = nullptr);
    ~BentchtopShellServices() override;

    /// Register L1 services and wire shared log/audit. Returns false when packages disabled or init fails.
    bool initialize(const QString& configRoot);

    bentchtop::core::module::ServiceRegistry* registry() const;
    bentchtop::modules::user_permission::IUserPermissionService* userPermission() const;
    bentchtop::modules::audit_log::IAuditLogService* auditLog() const;
    bentchtop::modules::system_settings::ISystemSettingsService* systemSettings() const;
    bentchtop::modules::instrument_control::IInstrumentControlService* instrumentControl() const;
    bentchtop::core::logging::ILogService* logService() const;
    bentchtop::modules::system_log::ISystemLogService* systemLog() const;

    bool isActive() const { return m_active; }
    QString configRoot() const { return m_configRoot; }

private:
    std::unique_ptr<bentchtop::core::module::ServiceRegistry> m_registry;
    std::unique_ptr<bentchtop::modules::system_log::ISystemLogService> m_systemLog;
    std::unique_ptr<bentchtop::modules::system_log::ISystemLogService> m_systemLogProxy;
    std::unique_ptr<bentchtop::modules::system_settings::ISystemSettingsService> m_systemSettings;
    QSharedPointer<QObject> m_instrumentControlHolder;
    bentchtop::modules::instrument_control::IInstrumentControlService* m_instrumentControl = nullptr;
    bentchtop::modules::user_permission::IUserPermissionService* m_userPermission = nullptr;
    bentchtop::modules::audit_log::IAuditLogService* m_auditLog = nullptr;
    bool m_active = false;
    QString m_configRoot;
};

#endif
