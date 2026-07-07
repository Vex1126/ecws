#include <QGuiApplication>
#include <QCoreApplication>
#include <QIcon>
#include <QObject>
#include <QDir>
#include <QFileInfo>
#include <QTimer>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QVector>
#include <QQuickStyle>
#include <QThread>
#include <QtGlobal>
#include <QByteArray>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <exception>
#include <vector>
#include "supervisor/Supervisor.h"
#include "ui/ConnectionStatusModel.h"
#include "child/ChildProcessRunner.h"
#include "config/ConfigLoader.h"
#include "config/ProcessConfigDef.h"
#include "config/ProcessConfigMapping.h"
#include "config/DaemonIdentityLoader.h"
#include "LoggerDll.h"
#include "i18n/AppI18n.h"

// 全局Supervisor指针，用于信号处理
static Supervisor* g_supervisor = nullptr;

static void applyApplicationIcon(QGuiApplication& app)
{
    const QString iconPath =
        QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("app.ico"));
    if (!QFileInfo::exists(iconPath))
        return;
    const QIcon icon(iconPath);
    if (!icon.isNull())
        app.setWindowIcon(icon);
}

static void daemonTerminateHandler()
{
    fprintf(stderr, "[DAEMON] std::terminate() called - uncaught exception or noexcept violation\n");
    fflush(stderr);
    std::abort();
}

static void bootstrapProcessLogger(const QString& processName)
{
    const int r = Logger_BootstrapFromAppDir();
    if (r != LOGGER_OK) {
        fprintf(stderr, "[DAEMON] Logger_BootstrapFromAppDir failed: %d (falling back to stderr for Qt logs)\n", r);
        fflush(stderr);
        return;
    }
    const QString baseName = processName.trimmed().isEmpty()
        ? QStringLiteral("ecws")
        : processName.trimmed();
    const QByteArray baseNameUtf8 = baseName.toUtf8();
    const int nameResult = Logger_SetLogBaseName(baseNameUtf8.constData());
    if (nameResult != LOGGER_OK) {
        fprintf(stderr, "[DAEMON] Logger_SetLogBaseName(%s) failed: %d\n",
                baseNameUtf8.constData(), nameResult);
        fflush(stderr);
    }
}

// 信号处理函数
void signalHandler(int signal)
{
    fprintf(stderr, "[DAEMON] Received signal: %d\n", signal);
    fflush(stderr);
    
    if (g_supervisor) {
        // 只有 master daemon 才响应退出信号
        // slave daemon 应该继续运行，等待成为 master
        if (g_supervisor->isMasterDaemon()) {
            auto* app = qobject_cast<QGuiApplication*>(QGuiApplication::instance());
            if (app) {
                QTimer::singleShot(100, app, [signal]() {
                    fprintf(stderr, "[DAEMON] Master daemon exiting due to signal: %d\n", signal);
                    fflush(stderr);
                    QCoreApplication::exit(0);
                });
            }
        } else {
            fprintf(stderr, "[DAEMON] Slave daemon ignoring signal %d (will continue running)\n", signal);
            fflush(stderr);
        }
    }
}

static QList<ProcessConfigDef> defaultProcessConfigsForChild()
{
    QList<ProcessConfigDef> configs;
    auto add = [&configs](const QString& name, int order, bool enabled, int delay, bool windowVisible,
                          const QString& param, const QString& processRole = QString()) {
        ProcessConfigDef pc;
        pc.name = name;
        pc.startupOrder = order;
        pc.enabled = enabled;
        pc.startupDelayMs = delay;
        pc.windowVisible = windowVisible;
        pc.parameter = param;
        pc.processRole = processRole;
        configs << pc;
    };
    add(QStringLiteral("ecws-master"), 0, true, 0, false, QStringLiteral(""),
        QLatin1String(DaemonProcessRoles::kSelfMaster));
    add(QStringLiteral("ecws-slave"), 1, true, 1000, false, QStringLiteral(""),
        QLatin1String(DaemonProcessRoles::kSelfSlave));
    return configs;
}

static QString parseChildProcessName(int argc, char* argv[])
{
    for (int i = 1; i < argc; ++i) {
        QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg.startsWith("--child=")) {
            return arg.mid(8).trimmed();
        }
        if (arg == "--child" && i + 1 < argc) {
            return QString::fromLocal8Bit(argv[i + 1]).trimmed();
        }
    }
    return QString();
}

/// 过滤掉 -qmljsdebugger 参数，避免 Debug 模式下 block 导致程序卡住
static QVector<char*> g_filteredArgs;

static QString parseLangOverride(int argc, char* argv[])
{
    for (int i = 1; i < argc; ++i) {
        QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg.startsWith(QStringLiteral("--lang=")))
            return arg.mid(7).trimmed();
    }
    return QString();
}

static void filterQmlDebuggerArgs(int& argc, char**& argv)
{
    g_filteredArgs.clear();
    g_filteredArgs.reserve(argc + 1);
    g_filteredArgs.append(argv[0]);  // 保留程序名
    for (int i = 1; i < argc; ++i) {
        QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg.startsWith("-qmljsdebugger=")) {
            continue;  // 跳过
        }
        g_filteredArgs.append(argv[i]);
    }
    if (g_filteredArgs.size() == argc) return;
    g_filteredArgs.append(nullptr);
    argc = g_filteredArgs.size() - 1;
    argv = g_filteredArgs.data();
}

/// 供主进程在 filter 之前取出，经环境变量转发给 primary-host（真正加载 qtbase|Main 的进程）
static QByteArray captureQmlDebuggerArgvToken(int argc, char** argv)
{
    for (int i = 1; i < argc; ++i) {
        const QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg.startsWith(QStringLiteral("-qmljsdebugger=")))
            return QByteArray(argv[i]);
    }
    return {};
}

/// 解析 daemon 模式：--showui 或 --noui，默认 showui
static bool parseShowUi(int argc, char* argv[])
{
    for (int i = 1; i < argc; ++i) {
        QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg == "--showui") return true;
        if (arg == "--noui") return false;
    }
    return true;  // 默认 showui
}

static bool applyDaemonWindowVisibleConfig(bool showUiByArgs)
{
    ConfigLoader loader;
    QList<ProcessConfigDef> configs;
    const QString configDir = ConfigLoader::defaultDaemonConfigDir();
    if (!loader.loadProcessConfigs(configs, configDir)) {
        Logger_WarnM("system", "daemon", "Master: Failed to load process configs from %s, keep showUi=%d",
            qPrintable(configDir), showUiByArgs ? 1 : 0);
        return showUiByArgs;
    }
    for (const auto& c : configs) {
        if (isDaemonSelfMasterConfig(c)) {
            return showUiByArgs && c.windowVisible;
        }
    }
    return showUiByArgs;
}

static void logWindowVisibilityDecisions(bool showUiByArgs, bool finalDaemonShowUi)
{
    ConfigLoader loader;
    QList<ProcessConfigDef> configs;
    const QString configDir = ConfigLoader::defaultDaemonConfigDir();
    if (!loader.loadProcessConfigs(configs, configDir)) {
        Logger_WarnM("system", "daemon", "WindowVisibleDecision: failed to load %s", qPrintable(configDir));
        return;
    }
    Logger_InfoM("system", "daemon", "WindowVisibleDecision: master showUi(arg)=%d final=%d",
                 showUiByArgs ? 1 : 0, finalDaemonShowUi ? 1 : 0);
    for (const auto& c : configs) {
        const bool finalVisible = isDaemonSelfMasterConfig(c) ? finalDaemonShowUi : c.windowVisible;
        Logger_InfoM("system", "daemon",
                     "WindowVisibleDecision: process=%s enabled=%d config.windowVisible=%d final.windowVisible=%d parameter=%s",
                     qPrintable(c.name),
                     c.enabled ? 1 : 0,
                     c.windowVisible ? 1 : 0,
                     finalVisible ? 1 : 0,
                     qPrintable(c.parameter));
    }
}

static QtMessageHandler g_daemonMasterQtChainPrev = nullptr;

static void daemonMasterQtMessageHandler(QtMsgType type, const QMessageLogContext& ctx, const QString& msg)
{
    if (type >= QtWarningMsg) {
        const bool highlight =
            msg.contains(QLatin1String("moveToThread"), Qt::CaseInsensitive)
            || msg.contains(QLatin1String("Cannot move"), Qt::CaseInsensitive)
            || msg.contains(QLatin1String("ReferenceError"))
            || msg.contains(QLatin1String("TypeError"));
        if (highlight) {
            fprintf(stderr, "[DAEMON][Qt-highlight] %s @%s:%u\n",
                    qPrintable(msg), ctx.file ? ctx.file : "?", unsigned(ctx.line));
            fflush(stderr);
        }
    }
    if (g_daemonMasterQtChainPrev)
        g_daemonMasterQtChainPrev(type, ctx, msg);
    else
        qt_message_output(type, ctx, msg);
}

struct DaemonMasterQtLogScope {
    DaemonMasterQtLogScope()
    {
        g_daemonMasterQtChainPrev = qInstallMessageHandler(daemonMasterQtMessageHandler);
    }
    ~DaemonMasterQtLogScope()
    {
        qInstallMessageHandler(g_daemonMasterQtChainPrev);
        g_daemonMasterQtChainPrev = nullptr;
    }
};

static void writeStartupLog(const char* msg)
{
    const char* tmp = getenv("TEMP");
    if (!tmp) tmp = getenv("TMP");
    if (!tmp) tmp = ".";
    char path[512];
#ifdef _WIN32
    snprintf(path, sizeof(path), "%s\\daemon_start.log", tmp);
#else
    snprintf(path, sizeof(path), "%s/daemon_start.log", tmp);
#endif
    FILE* f = fopen(path, "a");
    if (f) {
        fprintf(f, "%s\n", msg);
        fclose(f);
    }
}

int main(int argc, char *argv[])
{
    const QString childName = parseChildProcessName(argc, argv);
    // 仅主进程（Supervisor）去掉 -qmljsdebugger，避免主窗体不载 QML 时仍 block；子进程须保留该参数供 Qt 调试口。
    // 子进程直启：host-daemon --child=primary-host -qmljsdebugger=... 时也不剥离。
    if (childName.isEmpty()) {
        const QByteArray qmlDbgToken = captureQmlDebuggerArgvToken(argc, argv);
        if (!qmlDbgToken.isEmpty()) {
            qputenv("HOST_DAEMON_FORWARD_QMLJSDEBUGGER", qmlDbgToken);
            fprintf(stderr,
                    "[DAEMON] QML 调试：WelcomeView 等在子进程 primary-host。「运行」可加：--child=primary-host\n"
                    "  若主 daemon 未起，子进程会**自动**以 standalone 方式加载 QML；显式跳过 IPC 可设 MSHOST_CHILD_STANDALONE=1，\n"
                    "  若必须连上 IPC 否则退出则设 MSHOST_CHILD_REQUIRE_DAEMON_IPC=1。\n");
            fflush(stderr);
        }
        filterQmlDebuggerArgs(argc, argv);
    }
    writeStartupLog("main entered");
    const QString langOverride = parseLangOverride(argc, argv);
    if (!langOverride.isEmpty())
        AppI18n::setStartupLocaleOverride(langOverride);

    if (!childName.isEmpty()) {
        writeStartupLog("child mode");
        installDaemonChildQtMessageHandler(childName);
        fprintf(stderr, "[DAEMON] Child Qt message handler installed before QGuiApplication process=%s\n",
                qPrintable(childName));
        fflush(stderr);
#ifdef Q_OS_WIN
        {
            const QByteArray platform = qgetenv("QT_QPA_PLATFORM").toLower();
            if (platform == "offscreen" || platform == "minimal") {
                qputenv("QT_QPA_PLATFORM", "windows");
                fprintf(stderr,
                        "[DAEMON] Child process corrected QT_QPA_PLATFORM=%s to windows for visible Qt Quick UI\n",
                        platform.constData());
                fflush(stderr);
            }
            if (qgetenv("QT_QPA_FONTDIR").isEmpty())
                qputenv("QT_QPA_FONTDIR", "C:/Windows/Fonts");
        }
#endif
        // 可选诊断（定位 QObject::moveToThread / QML 加载）：在运行配置「环境」里设置
        // MSHOST_QML_IMPORT_TRACE=1 → QML_IMPORT_TRACE
        if (qEnvironmentVariableIntValue("MSHOST_QML_IMPORT_TRACE") == 1)
            qputenv("QML_IMPORT_TRACE", "1");
        // MSHOST_QT_LOGGING_RULES=qt.qml.models=true;qt.quick.*=true 等 → QT_LOGGING_RULES
        {
            const QByteArray rules = qgetenv("MSHOST_QT_LOGGING_RULES");
            if (!rules.isEmpty())
                qputenv("QT_LOGGING_RULES", rules);
        }
        // 子进程模式：须用 QGuiApplication 才能承载 Qt Quick 窗口
        QQuickStyle::setStyle(QStringLiteral("Basic"));
        QGuiApplication app(argc, argv);
        app.setApplicationName(DaemonIdentityLoader::loadFromAppDir().executableBasename);
        app.setOrganizationName(QStringLiteral("INESA"));
        app.setOrganizationDomain(QStringLiteral("inesa.com"));
        applyApplicationIcon(app);

        bootstrapProcessLogger(childName);
        AppI18n::installTranslators(&app, AppI18n::resolvedLocale());
        std::set_terminate(daemonTerminateHandler);
        signal(SIGINT, signalHandler);
        signal(SIGTERM, signalHandler);

        ConfigLoader loader;
        QList<ProcessConfigDef> configs;
        const QString configDir = ConfigLoader::defaultDaemonConfigDir();
        if (!loader.loadProcessConfigs(configs, configDir)) {
            Logger_WarnM("system", "daemon", "Child: Failed to load process configs from %s — using defaults for %s",
                qPrintable(configDir), qPrintable(childName));
            configs = defaultProcessConfigsForChild();
        }

        ProcessConfigDef config;
        for (const auto& c : configs) {
            if (c.name == childName) {
                config = c;
                break;
            }
        }
        if (config.name.isEmpty()) {
            Logger_ErrorM("system", "daemon", "Child: Process %s not found in config", qPrintable(childName));
            Logger_Flush();
            Logger_Release();
            return -1;
        }
        if (!config.enabled) {
            Logger_ErrorM("system", "daemon", "Child: Process %s is disabled", qPrintable(childName));
            Logger_Flush();
            Logger_Release();
            return -1;
        }
        Logger_InfoM("system", "daemon",
                     "WindowVisibleDecision: child=%s enabled=%d config.windowVisible=%d final.windowVisible=%d parameter=%s",
                     qPrintable(childName),
                     config.enabled ? 1 : 0,
                     config.windowVisible ? 1 : 0,
                     config.windowVisible ? 1 : 0,
                     qPrintable(config.parameter));

        fprintf(stderr, "[DAEMON] Child main pid=%lld process=%s thread=%p\n",
                static_cast<long long>(app.applicationPid()), qPrintable(childName),
                static_cast<void*>(QThread::currentThread()));
        fflush(stderr);

        ChildProcessRunner runner(childName, config);
        QObject::connect(&runner, &ChildProcessRunner::finished, &app, &QCoreApplication::quit);
        if (!runner.start()) {
            Logger_ErrorM("system", "daemon", "Child: Failed to start %s", qPrintable(childName));
            Logger_Flush();
            Logger_Release();
            return -1;
        }

        Logger_InfoM("system", "daemon", "Child %s entering event loop", qPrintable(childName));
        const int childExit = app.exec();
        fprintf(stderr, "[DAEMON] Child main process=%s pid=%lld app.exec returned exitCode=%d\n",
                qPrintable(childName), static_cast<long long>(app.applicationPid()), childExit);
        fflush(stderr);
        Logger_Flush();
        Logger_Release();
        return childExit;
    }

    // Master/Slave daemon 模式
    writeStartupLog("master/slave mode");
    const bool showUiByArgs = parseShowUi(argc, argv);
    bool showUi = showUiByArgs;
    writeStartupLog("creating QGuiApplication");
    QGuiApplication app(argc, argv);
    app.setApplicationName(DaemonIdentityLoader::loadFromAppDir().executableBasename);
    app.setOrganizationName(QStringLiteral("INESA"));
    app.setOrganizationDomain(QStringLiteral("inesa.com"));
    applyApplicationIcon(app);
    /* 须在 QGuiApplication 之后取 pid；带 pid 便于与 slave 交错输出时判断 moveToThread 来源 */
    fprintf(stderr, "[DAEMON] Starting master/slave daemon (pid=%lld)...\n",
            static_cast<long long>(app.applicationPid()));
    fflush(stderr);
    showUi = applyDaemonWindowVisibleConfig(showUi);
    logWindowVisibilityDecisions(showUiByArgs, showUi);

    {
        ConfigLoader loader;
        QList<ProcessConfigDef> bootConfigs;
        QString masterLogName = QString::fromLatin1(DaemonDefaultNames::kSelfMaster);
        if (loader.loadProcessConfigs(bootConfigs, ConfigLoader::defaultDaemonConfigDir())) {
            const QString n = processNameForRole(QLatin1String(DaemonProcessRoles::kSelfMaster), bootConfigs);
            if (!n.isEmpty())
                masterLogName = n;
        }
        bootstrapProcessLogger(masterLogName);
    }
    AppI18n::installTranslators(&app, AppI18n::resolvedLocale());
    std::set_terminate(daemonTerminateHandler);
    signal(SIGINT, signalHandler);
    signal(SIGTERM, signalHandler);

    try {
        DaemonMasterQtLogScope daemonQtLogScope;
        int result = -1;
        {
            writeStartupLog("creating Supervisor");
            Supervisor supervisor;
            g_supervisor = &supervisor;

            writeStartupLog("calling initialize");
            if (!supervisor.initialize(showUi)) {
                writeStartupLog("initialize FAILED");
                Logger_ErrorM("system", "daemon", "Failed to initialize daemon supervisor");
                g_supervisor = nullptr;
                Logger_Flush();
                Logger_Release();
                return -1;
            }

            writeStartupLog("initialize OK, scheduling showConnectionStatusWindow");
            if (showUi && supervisor.connectionStatusModel()) {
                QTimer::singleShot(0, &app, [&supervisor]() {
                    supervisor.showConnectionStatusWindow();
                });
            }

            writeStartupLog("entering app.exec");
            Logger_InfoM("system", "daemon", "Entering app.exec()");
            fflush(stdout); fflush(stderr);
            result = app.exec();
            writeStartupLog("app.exec returned");
            g_supervisor = nullptr;
        } // ~Supervisor：停止子进程等；须在 QGuiApplication 仍存在时完成

        // 在 QCoreApplication 仍有效时关闭 LoggerDll，避免 atexit 在 Qt 卸载后跨线程 flush 导致 macOS ARM 上 EXC_BAD_ACCESS
        Logger_Flush();
        Logger_Release();
        return result;
    } catch (const std::exception& e) {
        writeStartupLog("exception");
        Logger_ErrorM("system", "daemon", "Exception caught: %s", e.what());
        g_supervisor = nullptr;
        Logger_Flush();
        Logger_Release();
        return -1;
    } catch (...) {
        writeStartupLog("unknown exception");
        Logger_ErrorM("system", "daemon", "Unknown exception caught");
        g_supervisor = nullptr;
        Logger_Flush();
        Logger_Release();
        return -1;
    }
}
