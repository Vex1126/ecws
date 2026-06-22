#include "EcHostBentchtopStrict.h"

#include "BentchtopShellServices.h"
#include "db/DatabaseManager.h"
#include "LoggerDll.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "system_settings/ISystemSettingsService.h"
#endif

#include <QDir>

namespace ec_host::bentchtop {

QString resolveOverlayDbPath(const QString& appDir)
{
    const QString dbDir = QDir(appDir).filePath(QStringLiteral("db"));
    QDir().mkpath(dbDir);
    return QDir(dbDir).filePath(QStringLiteral("qtbase.db"));
}

PrimaryRuntimeBootstrapResult bootstrapPrimaryRuntime(BentchtopShellServices& services,
                                                      DatabaseManager& databaseManager,
                                                      const QString& configRoot,
                                                      const QString& overlayDbPath)
{
    PrimaryRuntimeBootstrapResult result;

#ifndef MS_EC_USE_BENTCHTOP_PACKAGES
    Q_UNUSED(services);
    Q_UNUSED(databaseManager);
    Q_UNUSED(configRoot);
    Q_UNUSED(overlayDbPath);
    result.ok = true;
    return result;
#else
    if (!services.initialize(configRoot)) {
        result.errorMessage =
            QStringLiteral("BentchtopShellServices::initialize 失败 (configRoot=%1)").arg(configRoot);
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }

    if (!services.userPermission()) {
        result.errorMessage = QStringLiteral("UserPermissionService 未注册");
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }
    if (!services.auditLog()) {
        result.errorMessage = QStringLiteral("AuditLogService 未注册");
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }
    if (!services.systemSettings()) {
        result.errorMessage = QStringLiteral("SystemSettingsService 未创建");
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }
    if (!services.systemSettings()->isReady()) {
        result.errorMessage = QStringLiteral("SystemSettingsService 未就绪");
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }
    if (!services.instrumentControl()) {
        result.errorMessage = QStringLiteral("InstrumentControlService 未注册");
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }

    databaseManager.setUserPermissionService(services.userPermission());
    databaseManager.setAuditLogService(services.auditLog());
    databaseManager.setSystemSettingsService(services.systemSettings());
    databaseManager.setInstrumentControlService(services.instrumentControl());

    if (!databaseManager.openDatabase(overlayDbPath)) {
        result.errorMessage =
            QStringLiteral("无法打开本地 overlay 数据库: %1").arg(overlayDbPath);
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }
    if (!databaseManager.initSchema()) {
        result.errorMessage = QStringLiteral("本地 overlay 数据库 schema 初始化失败");
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }

    Logger_InfoM("system", "BentchtopStrict",
                 "Primary runtime bootstrap OK (overlayDb=%s)", qPrintable(overlayDbPath));
    result.ok = true;
    return result;
#endif
}

} // namespace ec_host::bentchtop
