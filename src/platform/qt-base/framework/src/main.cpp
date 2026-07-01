#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QDir>
#include <QUrl>
#include "LoggerDll.h"
#include "welcome/BrandConfig.h"
#include "IdleSessionController.h"
#include "HostSession.h"
#include "db/DatabaseManager.h"
#include "bentchtop/BentchtopShellServices.h"
#include "bentchtop/EcHostBentchtopStrict.h"
#include "settings/DataStoragePathChecker.h"
#include "plugins/WorkbenchModuleHost.h"
#include "menu/MenuCatalogModel.h"
#include "bentchtop/EcHostShellBackends.h"
#include "EcHostPlatformResources.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    ec_host::registerPlatformResources();

    Logger_BootstrapFromAppDir();

    // Use Basic style for customizable controls (background, contentItem)
    QQuickStyle::setStyle("Basic");

    app.setApplicationName("qt-base");
    app.setApplicationDisplayName("Qt Base");

    // 初始化数据库与 Bentchtop L1（strict：失败则退出）
    DatabaseManager databaseManager;
    BentchtopShellServices bentchtopServices(&app);
    const QString appDir = QCoreApplication::applicationDirPath();
    const QString configRoot = appDir + QStringLiteral("/config");
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    const QString dbPath = ec_host::bentchtop::resolveOverlayDbPath(appDir);
    const auto boot = ec_host::bentchtop::bootstrapPrimaryRuntime(
        bentchtopServices, databaseManager, appDir, dbPath);
    if (!boot.ok) {
        Logger_ErrorM("system", "qt-base", "Primary runtime bootstrap failed: %s", qPrintable(boot.errorMessage));
        Logger_Flush();
        Logger_Release();
        return -1;
    }
    databaseManager.applyLogDirectoryFromDatabase(true);
    Logger_InfoM("system", "qt-base", "Database overlay initialized at %s", qPrintable(dbPath));
#else
    if (bentchtopServices.initialize(configRoot)) {
        databaseManager.setUserPermissionService(bentchtopServices.userPermission());
        databaseManager.setAuditLogService(bentchtopServices.auditLog());
        databaseManager.setSystemSettingsService(bentchtopServices.systemSettings());
        databaseManager.setInstrumentControlService(bentchtopServices.instrumentControl());
    }
    QString dbDir = appDir + "/db";
    QDir dir;
    if (!dir.exists(dbDir)) {
        dir.mkpath(dbDir);
    }
    QString dbPath = dbDir + "/qtbase.db";
    if (databaseManager.openDatabase(dbPath)) {
        if (databaseManager.initSchema()) {
            Logger_InfoM("system", "qt-base", "Database initialized at %s", qPrintable(dbPath));
        } else {
            Logger_WarnM("system", "qt-base", "Failed to init database schema");
        }
    } else {
        Logger_WarnM("system", "qt-base", "Failed to open database at %s", qPrintable(dbPath));
    }
#endif

    // 初始化品牌配置
    BrandConfig brandConfig;
    QString configPath = QCoreApplication::applicationDirPath() + "/config/brand-config.json";
    if (!brandConfig.loadFromFile(configPath)) {
        Logger_InfoM("system", "qt-base", "BrandConfig: Using default configuration");
    }

    IdleSessionController idleSession;
    HostSession hostSession(&databaseManager, &app);
    DataStoragePathChecker dataStoragePathCheck(&databaseManager);
    dataStoragePathCheck.refresh();
    {
        const QString idleMin = databaseManager.getLoginSetting(QStringLiteral("idle_timeout_minutes"));
        bool ok = false;
        const int m = idleMin.toInt(&ok);
        if (ok && m >= 1)
            idleSession.setIdleTimeoutMinutes(m);
    }

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("databaseManager", &databaseManager);
    engine.rootContext()->setContextProperty("brandConfig", &brandConfig);
    engine.rootContext()->setContextProperty("idleSession", &idleSession);
    engine.rootContext()->setContextProperty("hostSession", &hostSession);
    engine.rootContext()->setContextProperty("dataStoragePathCheck", &dataStoragePathCheck);
    // 供主页「仪器调优」tab 内 Loader 解析 bin/tune_calib_plugin/*.qml（避免 qt-base 链到 tuning_management 形成环）
    engine.rootContext()->setContextProperty(
        "msApplicationDirUrl",
        QUrl::fromLocalFile(QCoreApplication::applicationDirPath() + QLatin1Char('/')).toString());

    WorkbenchModuleHost workbenchPlugins(&app);
    MenuCatalogModel menuCatalog(&app);
    menuCatalog.setWorkbenchHost(&workbenchPlugins);
    menuCatalog.setDatabaseManager(&databaseManager);
    engine.rootContext()->setContextProperty("workbenchPlugins", &workbenchPlugins);
    engine.rootContext()->setContextProperty("menuCatalog", &menuCatalog);
    // 必须在 reloadFromManifest / 插件 on_engine_init 之前配置，否则 import Ms.* 无法解析
    engine.addImportPath(QCoreApplication::applicationDirPath());
    engine.addImportPath(QCoreApplication::applicationDirPath() + QStringLiteral("/qml"));
    engine.addImportPath(QCoreApplication::applicationDirPath() + QStringLiteral("/Ms"));
    workbenchPlugins.setQmlEngine(&engine);
    workbenchPlugins.reloadFromManifest();
    menuCatalog.rebuild();
    QObject::connect(&workbenchPlugins, &WorkbenchModuleHost::pluginsChanged, &menuCatalog, &MenuCatalogModel::rebuild);
    QObject::connect(&databaseManager, &DatabaseManager::sessionChanged, &menuCatalog, &MenuCatalogModel::reloadPermissions);

    ec_host::shell::EcHostShellBackends shellBackends(&app);
    const QString shellConfigRoot = bentchtopServices.configRoot().isEmpty()
        ? configRoot
        : bentchtopServices.configRoot();
    shellBackends.initialize(&bentchtopServices, &databaseManager, shellConfigRoot);
    shellBackends.registerContextProperties(engine.rootContext());

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [](QObject *obj, const QUrl &objUrl) {
        if (!obj) {
            Logger_ErrorM("system", "qt-base", "Failed to create QML object from: %s", qPrintable(objUrl.toString()));
        }
    }, Qt::QueuedConnection);

    engine.loadFromModule("qtbase", "Main");

    if (engine.rootObjects().isEmpty()) {
        Logger_ErrorM("system", "qt-base", "Failed to load QML");
        Logger_Flush();
        Logger_Release();
        return -1;
    }

    const int rc = app.exec();
    Logger_Flush();
    Logger_Release();
    return rc;
}
