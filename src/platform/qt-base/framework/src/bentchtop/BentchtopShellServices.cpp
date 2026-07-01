#include "BentchtopShellServices.h"

#include "LoggerDll.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES

#include "audit/AuditLogger.h"
#include "audit/SharedAuditLogger.h"
#include "audit_log/AuditLogBootstrap.h"
#include "audit_log/IAuditLogService.h"
#include "audit_log/ModuleServiceIds.h"
#include "logging/LogServiceFactory.h"
#include "logging/QtLogMessageHandler.h"
#include "module/ServiceRegistry.h"
#include "system_log/ISystemLogService.h"
#include "system_log/SystemLogServiceFactory.h"
#include "system_settings/ISystemSettingsService.h"
#include "system_settings/SystemSettingsServiceFactory.h"
#include "instrument_control/InstrumentControlService.h"
#include "instrument_control/ModuleServiceIds.h"
#include "user_permission/IUserPermissionService.h"
#include "user_permission/ModuleServiceIds.h"
#include "user_permission/UserPermissionBootstrap.h"
#include "user_permission/UserPermissionService.h"

#include <QCoreApplication>
#include <QDir>
#include <QMetaObject>
#include <QSharedPointer>
#include <QThread>

#endif

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
namespace {

class LogServiceMainThreadProxy : public bentchtop::modules::system_log::ISystemLogService
{
public:
    LogServiceMainThreadProxy(bentchtop::modules::system_log::ISystemLogService* inner,
                              QCoreApplication* app)
        : m_inner(inner)
        , m_app(app)
    {
    }

    QList<bentchtop::core::logging::LogRecord> entries() const override
    {
        return m_inner ? m_inner->entries() : QList<bentchtop::core::logging::LogRecord>{};
    }

    void appendEntry(const bentchtop::core::logging::LogRecord& record) override
    {
        if (!m_inner || !m_app)
            return;

        if (QThread::currentThread() == m_app->thread()) {
            m_inner->appendEntry(record);
            return;
        }

        QMetaObject::invokeMethod(
            m_app,
            [this, record]() {
                if (m_inner)
                    m_inner->appendEntry(record);
            },
            Qt::QueuedConnection);
    }

    void clear() override
    {
        if (m_inner)
            m_inner->clear();
    }

    void reload() override
    {
        if (m_inner)
            m_inner->reload();
    }

    void setConfigRoot(const QString& configRoot) override
    {
        if (m_inner)
            m_inner->setConfigRoot(configRoot);
    }

    void applyPolicy(const bentchtop::core::logging::LoggingPolicy& policy) override
    {
        if (m_inner)
            m_inner->applyPolicy(policy);
    }

private:
    bentchtop::modules::system_log::ISystemLogService* m_inner = nullptr;
    QCoreApplication* m_app = nullptr;
};

} // namespace
#endif

BentchtopShellServices::BentchtopShellServices(QObject* parent)
    : QObject(parent)
{
}

BentchtopShellServices::~BentchtopShellServices() = default;

bool BentchtopShellServices::initialize(const QString& configRoot)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (m_active)
        return true;

    const QString root = QDir(configRoot).absolutePath();
    if (root.isEmpty()) {
        Logger_WarnM("system", "BentchtopShellServices", "empty configRoot");
        return false;
    }

    QDir().mkpath(QDir(root).absoluteFilePath(QStringLiteral("../data/platform")));

    m_registry = std::make_unique<bentchtop::core::module::ServiceRegistry>();
    bentchtop::modules::user_permission::registerUserPermissionServiceIfNeeded(m_registry.get());
    bentchtop::modules::audit_log::registerAuditLogServiceIfNeeded(m_registry.get());

    m_systemLog = bentchtop::modules::system_log::createSystemLogService(root);
    if (m_systemLog) {
        m_systemLogProxy = std::make_unique<LogServiceMainThreadProxy>(
            m_systemLog.get(), QCoreApplication::instance());
        bentchtop::core::logging::setSharedLogService(m_systemLogProxy.get());
    }

    m_systemSettings = bentchtop::modules::system_settings::createSystemSettingsService();
    if (m_systemSettings)
        m_systemSettings->setConfigRoot(root);

    auto instrumentControl = QSharedPointer<bentchtop::modules::instrument_control::InstrumentControlService>::create();
    instrumentControl->configureSharedAudit(bentchtop::core::audit::sharedAuditLogger());
    instrumentControl->setConfigRoot(root);
    m_instrumentControlHolder = instrumentControl;
    m_instrumentControl = instrumentControl.data();
    m_registry->registerService(
        QString::fromLatin1(bentchtop::modules::instrument_control::kInstrumentControlServiceId),
        instrumentControl);

    const auto permissionObj =
        m_registry->service(QString::fromLatin1(bentchtop::modules::user_permission::kUserPermissionServiceId));
    m_userPermission = qobject_cast<bentchtop::modules::user_permission::IUserPermissionService*>(permissionObj.data());

    const auto auditObj =
        m_registry->service(QString::fromLatin1(bentchtop::modules::audit_log::kAuditLogServiceId));
    m_auditLog = qobject_cast<bentchtop::modules::audit_log::IAuditLogService*>(auditObj.data());

    if (m_userPermission)
        m_userPermission->setConfigRoot(root);
    if (m_auditLog)
        m_auditLog->setConfigRoot(root);
    if (m_systemLog)
        m_systemLog->applyPolicy({});

    if (auto* permissionImpl =
            qobject_cast<bentchtop::modules::user_permission::UserPermissionService*>(permissionObj.data())) {
        permissionImpl->setLogService(bentchtop::core::logging::sharedLogService());
        if (m_auditLog) {
            bentchtop::core::audit::AuditLogger* appAudit = bentchtop::core::audit::sharedAuditLogger();
            appAudit->setSoftwareInfo(QStringLiteral("EC Workstation"),
                                      QCoreApplication::applicationVersion());
            appAudit->setAuditSink(
                [audit = m_auditLog](const bentchtop::core::audit::AuditWriteRequest& request) {
                    audit->appendFromWriteRequest(request);
                });
            permissionImpl->setAuditLogger(appAudit);
        }
    }

    if (!m_userPermission) {
        Logger_WarnM("system", "BentchtopShellServices", "UserPermissionService not registered");
        return false;
    }

    m_configRoot = root;
    m_active = true;
    Logger_InfoM("system", "BentchtopShellServices", "L1 services ready (configRoot=%s)", qPrintable(root));
    return true;
#else
    Q_UNUSED(configRoot);
    return false;
#endif
}

bentchtop::core::module::ServiceRegistry* BentchtopShellServices::registry() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_registry.get();
#else
    return nullptr;
#endif
}

bentchtop::modules::user_permission::IUserPermissionService* BentchtopShellServices::userPermission() const
{
    return m_userPermission;
}

bentchtop::modules::audit_log::IAuditLogService* BentchtopShellServices::auditLog() const
{
    return m_auditLog;
}

bentchtop::modules::system_settings::ISystemSettingsService* BentchtopShellServices::systemSettings() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_systemSettings.get();
#else
    return nullptr;
#endif
}

bentchtop::modules::instrument_control::IInstrumentControlService* BentchtopShellServices::instrumentControl() const
{
    return m_instrumentControl;
}

bentchtop::core::logging::ILogService* BentchtopShellServices::logService() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_systemLogProxy ? m_systemLogProxy.get() : m_systemLog.get();
#else
    return nullptr;
#endif
}

bentchtop::modules::system_log::ISystemLogService* BentchtopShellServices::systemLog() const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    return m_systemLog.get();
#else
    return nullptr;
#endif
}
