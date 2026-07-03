#include "EcHostShellBackends.h"

#include "BentchtopShellServices.h"
#include "EcHostFuncKeyMap.h"
#include "db/DatabaseManager.h"
#include "LoggerDll.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES

#include "AuditBackend.h"
#include "LoggingSettingsResolver.h"
#include "SystemLogBackend.h"
#include "SystemSettingsBackend.h"
#include "UserBackend.h"
#include "UserManagementBackend.h"

#include "audit/AuditLogger.h"
#include "audit/SharedAuditLogger.h"
#include "audit_log/IAuditLogService.h"
#include "audit_log/ModuleServiceIds.h"
#include "logging/LoggingPolicy.h"
#include "logging/QtLogMessageHandler.h"
#include "module/ServiceRegistry.h"
#include "system_log/ISystemLogService.h"
#include "system_settings/ISettingsRepository.h"
#include "system_settings/ISystemSettingsService.h"
#include "system_settings/SettingsRepositoryFactory.h"
#include "user_permission/IUserPermissionService.h"
#include "user_permission/ModuleServiceIds.h"
#include "user_permission/UserPermissionService.h"

#include <QDir>
#include <QQmlContext>

namespace {

void activateObjectSignal(QObject* object, const char* signalName)
{
    if (!object)
        return;
    const QMetaObject* meta = object->metaObject();
    const int index = meta->indexOfSignal(signalName);
    if (index >= 0)
        QMetaObject::activate(object, meta, index, nullptr);
}

void publishUserBackendSessionSignals(UserBackend* backend)
{
    if (!backend)
        return;
    activateObjectSignal(backend, "currentUserChanged()");
    activateObjectSignal(backend, "sessionProfileChanged()");
    activateObjectSignal(backend, "isLoggedInChanged()");
    activateObjectSignal(backend, "permissionsChanged()");
}

constexpr auto kLoggingLogPathKey = "logging.logPath";

bool hasUserLogPathOverride(const QString& configRoot)
{
    const std::unique_ptr<bentchtop::modules::system_settings::ISettingsRepository> repository =
        bentchtop::modules::system_settings::createSettingsRepository();
    repository->setConfigRoot(configRoot);
    if (!repository->isReady())
        return false;
    return repository->userOverrides().contains(QString::fromLatin1(kLoggingLogPathKey));
}

bentchtop::core::logging::LoggingPolicy resolveLoggingPolicy(BentchtopShellServices* services,
                                                             const QString& configRoot,
                                                             SystemSettingsBackend* settingsBackend)
{
    const bentchtop::core::logging::LoggingPolicy configPolicy =
        bentchtop::backend::logging::LoggingSettingsResolver::resolve(configRoot);

    if (!settingsBackend)
        return configPolicy;

    bentchtop::core::logging::LoggingPolicy policy = settingsBackend->appliedLoggingPolicy();
    Q_UNUSED(services);
    if (!hasUserLogPathOverride(configRoot))
        policy.logDirectory = configPolicy.logDirectory;
    else if (policy.logDirectory.isEmpty())
        policy.logDirectory = configPolicy.logDirectory;
    return policy;
}

} // namespace

#endif // MS_EC_USE_BENTCHTOP_PACKAGES

namespace ec_host::shell {

EcHostShellBackends::EcHostShellBackends(QObject* parent)
    : QObject(parent)
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    , m_loggingPolicy(std::make_unique<bentchtop::core::logging::LoggingPolicy>())
#endif
{
}

EcHostShellBackends::~EcHostShellBackends() = default;

bool EcHostShellBackends::initialize(BentchtopShellServices* services,
                                     DatabaseManager* databaseManager,
                                     const QString& configRoot)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (m_active)
        return true;
    if (!services || !services->isActive() || !databaseManager) {
        Logger_WarnM("system", "EcHostShellBackends", "Bentchtop services not ready; backends skipped");
        return false;
    }

    m_services = services;
    m_databaseManager = databaseManager;
    m_configRoot = QDir(configRoot).absolutePath();

    auto* userPermission = services->userPermission();
    auto* auditLog = services->auditLog();
    if (!userPermission) {
        Logger_WarnM("system", "EcHostShellBackends", "UserPermissionService unavailable");
        return false;
    }

    m_userBackend = std::make_unique<UserBackend>(userPermission, this);
    m_userMgmtBackend = std::make_unique<UserManagementBackend>(userPermission, this);
    m_auditBackend = std::make_unique<AuditBackend>(auditLog, this);
    m_systemLogBackend = std::make_unique<SystemLogBackend>(this);
    m_systemSettingsBackend = std::make_unique<SystemSettingsBackend>(this);
    m_systemSettingsBackend->setConfigRoot(m_configRoot);

    m_auditBackend->setActorProvider([this]() {
        return m_userBackend ? m_userBackend->currentUser() : QString();
    });
    m_auditBackend->setPermissionChecker([this](const QString& category, const QString& key) {
        return m_userBackend && m_userBackend->hasPermission(category, key);
    });
    m_auditBackend->refreshPermissions();

    if (auto* appAuditLogger = bentchtop::core::audit::sharedAuditLogger()) {
        appAuditLogger->setActorProvider([this]() {
            return m_userBackend ? m_userBackend->currentUser() : QString();
        });
    }

    QObject::connect(m_userBackend.get(), SIGNAL(permissionsChanged()), this,
                     SLOT(onShellUserPermissionsChanged()));
    QObject::connect(m_userBackend.get(), SIGNAL(loginSucceeded()), this,
                     SLOT(onShellUserPermissionsChanged()));

    if (services->registry()) {
        const auto auditObj = services->registry()->service(
            QString::fromLatin1(bentchtop::modules::audit_log::kAuditLogServiceId));
        if (auditObj) {
            QObject::connect(auditObj.data(), SIGNAL(auditLogged(qint64)), m_auditBackend.get(),
                             SLOT(refreshRecords()));
            QObject::connect(auditObj.data(), SIGNAL(reviewSubmitted(qint64)), m_auditBackend.get(),
                             SLOT(refreshRecords()));
        }
    }

    bentchtop::modules::user_permission::UserPermissionService* permissionImpl = nullptr;
    if (services->registry()) {
        const auto permissionObj = services->registry()->service(
            QString::fromLatin1(bentchtop::modules::user_permission::kUserPermissionServiceId));
        permissionImpl = qobject_cast<bentchtop::modules::user_permission::UserPermissionService*>(
            permissionObj.data());
    }

    applyLoginSettingsToPermissionService();
    syncSettingsAccess();

    QObject::connect(m_systemSettingsBackend.get(), SIGNAL(saveSucceeded()), this,
                     SLOT(onShellSettingsSaved()));
    QObject::connect(m_userBackend.get(), SIGNAL(loggedOut()), this, SLOT(onShellUserLoggedOut()));

    if (permissionImpl) {
        QObject::connect(permissionImpl, SIGNAL(sessionExpired()), m_userBackend.get(),
                         SLOT(handleSessionExpired()));
        QObject::connect(permissionImpl, SIGNAL(auditLogged()), m_systemLogBackend.get(),
                         SLOT(refreshLogs()));
    }

    applyLoggingPolicy();
    m_active = true;
    Logger_InfoM("system", "EcHostShellBackends", "Bentchtop QML backends registered (configRoot=%s)",
                 qPrintable(m_configRoot));
    return true;
#else
    Q_UNUSED(services);
    Q_UNUSED(databaseManager);
    Q_UNUSED(configRoot);
    return false;
#endif
}

void EcHostShellBackends::registerContextProperties(QQmlContext* context) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!context || !m_active)
        return;
    context->setContextProperty(QStringLiteral("userBackend"), m_userBackend.get());
    context->setContextProperty(QStringLiteral("userMgmtBackend"), m_userMgmtBackend.get());
    context->setContextProperty(QStringLiteral("auditBackend"), m_auditBackend.get());
    context->setContextProperty(QStringLiteral("systemLogBackend"), m_systemLogBackend.get());
    context->setContextProperty(QStringLiteral("systemSettingsBackend"), m_systemSettingsBackend.get());
#else
    Q_UNUSED(context);
#endif
}

bool EcHostShellBackends::hasFullAccess() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_active && m_userBackend && m_userBackend->hasFullAccess();
#else
    return false;
#endif
}

bool EcHostShellBackends::hasPermissionForFunctionKey(const QString& functionKey) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    const QString fk = functionKey.trimmed();
    if (fk.isEmpty())
        return false;
    if (!m_active || !m_userBackend)
        return false;
    if (m_userBackend->hasFullAccess())
        return true;

    QString category;
    QString permKey;
    if (ec_host::funcKeyToL1Permission(fk, &category, &permKey))
        return m_userBackend->hasPermission(category, permKey);

    return fk.startsWith(QStringLiteral("nav.shell."))
        || fk.startsWith(QStringLiteral("nav.about"))
        || fk == QStringLiteral("nav.shell.home");
#else
    Q_UNUSED(functionKey);
    return false;
#endif
}

void EcHostShellBackends::onShellUserPermissionsChanged()
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    syncSettingsAccess();
    if (m_auditBackend)
        m_auditBackend->refreshPermissions();
#endif
}

void EcHostShellBackends::onShellUserLoggedOut()
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    syncSettingsAccess();
#endif
}

void EcHostShellBackends::onShellSettingsSaved()
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    applyLoginSettingsToPermissionService();
    applyLoggingPolicy();
#endif
}

void EcHostShellBackends::syncSettingsAccess()
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (m_systemSettingsBackend && m_userBackend)
        m_systemSettingsBackend->setIsAdmin(m_userBackend->hasFullAccess());
#endif
}

void EcHostShellBackends::applyLoginSettingsToPermissionService()
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!m_services || !m_systemSettingsBackend)
        return;
    bentchtop::modules::user_permission::UserPermissionService* permissionImpl = nullptr;
    if (m_services->registry()) {
        const auto permissionObj = m_services->registry()->service(
            QString::fromLatin1(bentchtop::modules::user_permission::kUserPermissionServiceId));
        permissionImpl = qobject_cast<bentchtop::modules::user_permission::UserPermissionService*>(
            permissionObj.data());
    }
    if (!permissionImpl)
        return;
    permissionImpl->setLogService(bentchtop::core::logging::sharedLogService());
    permissionImpl->applyLoginSettings(
        m_systemSettingsBackend->appliedSessionTimeoutMinutes(),
        m_systemSettingsBackend->appliedMaxLoginAttempts(),
        m_systemSettingsBackend->appliedLockoutMinutes(),
        m_systemSettingsBackend->appliedPasswordMinLength(),
        m_systemSettingsBackend->appliedRequireSpecialChar(),
        m_systemSettingsBackend->appliedInitialPassword());
#endif
}

void EcHostShellBackends::applyLoggingPolicy()
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!m_services || !m_systemSettingsBackend)
        return;

    if (!m_loggingPolicy)
        m_loggingPolicy = std::make_unique<bentchtop::core::logging::LoggingPolicy>();

    *m_loggingPolicy = resolveLoggingPolicy(m_services, m_configRoot, m_systemSettingsBackend.get());

    if (auto* systemLogService = m_services->systemLog())
        systemLogService->applyPolicy(*m_loggingPolicy);

    m_systemLogBackend->applyLoggingSettings(m_systemSettingsBackend->appliedShowRealtimeLog());

    if (m_loggingHandlerInstalled)
        bentchtop::core::logging::QtLogMessageHandler::setPolicy(m_loggingPolicy.get());
    else {
        bentchtop::core::logging::QtLogMessageHandler::install(m_loggingPolicy.get());
        m_loggingHandlerInstalled = true;
    }
#endif
}

} // namespace ec_host::shell
