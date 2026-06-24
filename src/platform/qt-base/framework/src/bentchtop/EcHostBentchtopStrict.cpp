#include "EcHostBentchtopStrict.h"

#include "BentchtopShellServices.h"
#include "db/DatabaseManager.h"
#include "LoggerDll.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "system_settings/ISystemSettingsService.h"
#endif

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

namespace ec_host::bentchtop {

namespace {

bool canWriteDirectory(const QString& dirPath)
{
    QDir dir(dirPath);
    if (!dir.exists() && !QDir().mkpath(dirPath))
        return false;
    const QString probe = QDir(dirPath).filePath(QStringLiteral(".write_probe"));
    QFile probeFile(probe);
    if (!probeFile.open(QIODevice::WriteOnly))
        return false;
    probeFile.remove();
    return true;
}

bool copyFileIfNewer(const QString& src, const QString& dst)
{
    if (!QFile::exists(src))
        return false;
    if (QFile::exists(dst)) {
        const QFileInfo srcInfo(src);
        const QFileInfo dstInfo(dst);
        if (dstInfo.lastModified() >= srcInfo.lastModified())
            return true;
    }
    QDir().mkpath(QFileInfo(dst).absolutePath());
    if (QFile::exists(dst))
        QFile::remove(dst);
    return QFile::copy(src, dst);
}

bool writeRuntimeAppConfig(const QString& configRoot)
{
    QJsonObject appSection;
    appSection.insert(QStringLiteral("name"), QStringLiteral("电化学工作站"));
    appSection.insert(QStringLiteral("version"), QStringLiteral("3.2.1"));
    appSection.insert(QStringLiteral("locale"), QStringLiteral("zh_CN"));
    appSection.insert(QStringLiteral("dataRoot"), QStringLiteral("./data"));

    QJsonObject pathsSection;
    pathsSection.insert(QStringLiteral("database"), QStringLiteral("./data/platform"));

    QJsonObject processesSection;
    processesSection.insert(QStringLiteral("mode"), QStringLiteral("single"));
    processesSection.insert(QStringLiteral("main"), QJsonObject{{QStringLiteral("enabled"), true}});

    QJsonObject root;
    root.insert(QStringLiteral("app"), appSection);
    root.insert(QStringLiteral("paths"), pathsSection);
    root.insert(QStringLiteral("processes"), processesSection);

    const QString outPath = QDir(configRoot).absoluteFilePath(QStringLiteral("app/app_config.json"));
    QDir().mkpath(QFileInfo(outPath).absolutePath());

    QFile out(outPath);
    if (!out.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    out.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    return true;
}

bool writeRuntimeDatabaseConfig(const QString& configRoot, const QString& platformDbPath)
{
    QJsonObject dbSection;
    dbSection.insert(QStringLiteral("driver"), QStringLiteral("QSQLITE"));
    dbSection.insert(QStringLiteral("fileName"), QDir::fromNativeSeparators(platformDbPath));
    dbSection.insert(QStringLiteral("connectionName"), QStringLiteral("bentchtop_platform"));

    QJsonObject root;
    root.insert(QStringLiteral("database"), dbSection);
    root.insert(QStringLiteral("pool"),
               QJsonObject{
                   {QStringLiteral("maxConnections"), 4},
                   {QStringLiteral("connectionTimeoutMs"), 3000},
               });
    root.insert(QStringLiteral("migration"),
               QJsonObject{
                   {QStringLiteral("autoMigrate"), true},
                   {QStringLiteral("schemaVersion"), 1},
               });

    const QString outPath =
        QDir(configRoot).absoluteFilePath(QStringLiteral("database/database_config.json"));
    QDir().mkpath(QFileInfo(outPath).absolutePath());

    QFile out(outPath);
    if (!out.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    out.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    return true;
}

QString resolvePackagedRuntimeConfigRoot(const QString& appDir, QString* errorMessage)
{
    const QString installConfig = QDir(appDir).absoluteFilePath(QStringLiteral("config"));
    const QString seedDb = QDir(installConfig).absoluteFilePath(QStringLiteral("seed/platform.db"));
    if (!QFile::exists(seedDb)) {
        if (errorMessage)
            *errorMessage = QStringLiteral("缺少预置 platform 数据库: %1").arg(seedDb);
        return {};
    }

    QString runtimeBase = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    if (runtimeBase.isEmpty())
        runtimeBase = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
    runtimeBase = QDir(runtimeBase).absoluteFilePath(QStringLiteral("bentchtop-runtime"));

    const QString configRoot = QDir(runtimeBase).absoluteFilePath(QStringLiteral("config"));
    const QString platformDbPath =
        QDir(runtimeBase).absoluteFilePath(QStringLiteral("data/platform/platform.db"));

    if (!QDir().mkpath(QFileInfo(platformDbPath).absolutePath())) {
        if (errorMessage)
            *errorMessage = QStringLiteral("无法创建 L1 数据目录: %1").arg(platformDbPath);
        return {};
    }

    if (!copyFileIfNewer(seedDb, platformDbPath)) {
        if (errorMessage)
            *errorMessage = QStringLiteral("无法部署 platform.db: %1 -> %2").arg(seedDb, platformDbPath);
        return {};
    }

    const QString permissionsSrc = QDir(installConfig).absoluteFilePath(QStringLiteral("permissions"));
    const QString permissionsDst = QDir(configRoot).absoluteFilePath(QStringLiteral("permissions"));
    if (QDir(permissionsSrc).exists()) {
        QDir().mkpath(permissionsDst);
        const QStringList entries = QDir(permissionsSrc).entryList(QDir::Files);
        for (const QString& name : entries)
            copyFileIfNewer(QDir(permissionsSrc).absoluteFilePath(name),
                            QDir(permissionsDst).absoluteFilePath(name));
    }

    const QString migrationsSrc = QDir(installConfig).absoluteFilePath(QStringLiteral("migrations"));
    const QString migrationsDst = QDir(configRoot).absoluteFilePath(QStringLiteral("migrations"));
    if (QDir(migrationsSrc).exists()) {
        QDir().mkpath(migrationsDst);
        const QStringList modules = QDir(migrationsSrc).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        for (const QString& module : modules) {
            const QString srcModule = QDir(migrationsSrc).absoluteFilePath(module);
            const QString dstModule = QDir(migrationsDst).absoluteFilePath(module);
            QDir().mkpath(dstModule);
            const QStringList files = QDir(srcModule).entryList(QDir::Files);
            for (const QString& name : files)
                copyFileIfNewer(QDir(srcModule).absoluteFilePath(name),
                                QDir(dstModule).absoluteFilePath(name));
        }
    }

    if (!writeRuntimeAppConfig(configRoot)) {
        if (errorMessage)
            *errorMessage = QStringLiteral("无法写入运行时 app/app_config.json");
        return {};
    }

    if (!writeRuntimeDatabaseConfig(configRoot, platformDbPath)) {
        if (errorMessage)
            *errorMessage = QStringLiteral("无法写入运行时 database_config.json");
        return {};
    }

    Logger_InfoM("system", "BentchtopStrict",
                 "Using packaged L1 runtime (configRoot=%s platformDb=%s)",
                 qPrintable(configRoot), qPrintable(platformDbPath));
    return configRoot;
}

QString resolveBentchtopConfigRoot(const QString& appDir, QString* errorMessage)
{
    const QString installConfig = QDir(appDir).absoluteFilePath(QStringLiteral("config"));
    const QString seedDb = QDir(installConfig).absoluteFilePath(QStringLiteral("seed/platform.db"));

    if (QFile::exists(seedDb))
        return resolvePackagedRuntimeConfigRoot(appDir, errorMessage);

    const QString localPlatformDir = QDir(appDir).absoluteFilePath(QStringLiteral("data/platform"));
    if (canWriteDirectory(localPlatformDir))
        return installConfig;

    return installConfig;
}

PrimaryRuntimeBootstrapResult bootstrapWithConfigRoot(BentchtopShellServices& services,
                                                      DatabaseManager& databaseManager,
                                                      const QString& configRoot,
                                                      const QString& overlayDbPath)
{
    PrimaryRuntimeBootstrapResult result;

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
        result.errorMessage = QStringLiteral("SystemSettingsService 未就绪 (configRoot=%1)").arg(configRoot);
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
                 "Primary runtime bootstrap OK (configRoot=%s overlayDb=%s)",
                 qPrintable(configRoot), qPrintable(overlayDbPath));
    result.ok = true;
    return result;
}

} // namespace

QString resolveOverlayDbPath(const QString& appDir)
{
    const QString localDb = QDir(appDir).filePath(QStringLiteral("db"));
    if (canWriteDirectory(localDb))
        return QDir(localDb).filePath(QStringLiteral("qtbase.db"));

    QString fallback = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    if (fallback.isEmpty())
        fallback = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
    fallback = QDir(fallback).absoluteFilePath(QStringLiteral("db"));
    QDir().mkpath(fallback);
    return QDir(fallback).absoluteFilePath(QStringLiteral("qtbase.db"));
}

PrimaryRuntimeBootstrapResult bootstrapPrimaryRuntime(BentchtopShellServices& services,
                                                      DatabaseManager& databaseManager,
                                                      const QString& appDir,
                                                      const QString& overlayDbPath)
{
    PrimaryRuntimeBootstrapResult result;

#ifndef MS_EC_USE_BENTCHTOP_PACKAGES
    Q_UNUSED(services);
    Q_UNUSED(databaseManager);
    Q_UNUSED(appDir);
    Q_UNUSED(overlayDbPath);
    result.ok = true;
    return result;
#else
    QString configError;
    const QString configRoot = resolveBentchtopConfigRoot(appDir, &configError);
    if (configRoot.isEmpty()) {
        result.errorMessage = configError.isEmpty()
            ? QStringLiteral("无法解析 Bentchtop configRoot")
            : configError;
        Logger_ErrorM("system", "BentchtopStrict", "%s", qPrintable(result.errorMessage));
        return result;
    }

    result = bootstrapWithConfigRoot(services, databaseManager, configRoot, overlayDbPath);
    if (result.ok)
        return result;

    const QString installConfig = QDir(appDir).absoluteFilePath(QStringLiteral("config"));
    if (configRoot == installConfig) {
        QString packagedError;
        const QString packagedRoot = resolvePackagedRuntimeConfigRoot(appDir, &packagedError);
        if (!packagedRoot.isEmpty() && packagedRoot != installConfig)
            result = bootstrapWithConfigRoot(services, databaseManager, packagedRoot, overlayDbPath);
        else if (!packagedError.isEmpty())
            result.errorMessage += QStringLiteral(" | ") + packagedError;
    }
    return result;
#endif
}

} // namespace ec_host::bentchtop
