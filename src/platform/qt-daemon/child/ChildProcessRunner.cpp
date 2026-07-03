#include "ChildProcessRunner.h"
#include "ipc/DaemonIpcClient.h"
#include "ipc/MessageDef.h"
#include "utils/ChildProcessPidFile.h"
#include "bentchtop/EcHostShellBackends.h"
#include "EcHostPlatformResources.h"
#include <QCoreApplication>
#include <QPluginLoader>
#include <QJsonObject>
#include <QFile>
#include <QFileInfo>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QUrl>
#include <QLibraryInfo>
#include <QDir>
#include <QStandardPaths>
#include <QQmlError>
#include <QRegularExpression>
#include <QStringList>
#include <QJsonDocument>
#include <QVariantMap>
#include <QThread>
#include <QTimer>
#include <QtGlobal>
#include <memory>

#include "LoggerDll.h"
#include "db/DatabaseManager.h"
#include "welcome/BrandConfig.h"
#include "IdleSessionController.h"
#include "plugins/WorkbenchModuleHost.h"
#include "menu/MenuCatalogModel.h"
#include "settings/DataStoragePathChecker.h"
#include "HostSession.h"
#include "i18n/AppI18n.h"
#include "shell/DaemonShutdownIpc.h"
#include "bentchtop/BentchtopShellServices.h"
#include "bentchtop/EcHostBentchtopStrict.h"
#include "config/ProcessConfigMapping.h"
#include "pdfium/help_pdf_context.h"

#include <cstdio>

#ifdef Q_OS_WIN
#include <windows.h>
#endif

static QtMessageHandler g_prevChildQtMsg = nullptr;
static QByteArray g_childQtMsgProcUtf8;

static void childRunnerQtMessageHandler(QtMsgType type, const QMessageLogContext& ctx, const QString& msg)
{
    if (type >= QtWarningMsg) {
        const bool moveThreadWarn =
            msg.contains(QLatin1String("moveToThread"), Qt::CaseInsensitive)
            || (msg.contains(QLatin1String("Cannot move"), Qt::CaseInsensitive)
                && msg.contains(QLatin1String("parent"), Qt::CaseInsensitive));
        const bool highlight =
            moveThreadWarn
            || msg.contains(QLatin1String("ReferenceError"))
            || msg.contains(QLatin1String("TypeError"))
            || msg.contains(QLatin1String("Binding loop"))
            || msg.contains(QLatin1String("[qt-base][Main]"))
            || msg.contains(QLatin1String("[qt-base][auth]"))
            || msg.contains(QLatin1String("[Ms.PrimaryUI]"));
        if (highlight) {
            fprintf(stderr, "[ChildProcessRunner][Qt-highlight][%s] %s @%s:%u",
                    g_childQtMsgProcUtf8.constData(),
                    qPrintable(msg),
                    ctx.file ? ctx.file : "?",
                    unsigned(ctx.line));
            if (ctx.function)
                fprintf(stderr, " [%s]", ctx.function);
            if (ctx.category)
                fprintf(stderr, " [cat=%s]", ctx.category);
            fprintf(stderr, "\n");
            if (moveThreadWarn) {
                QThread* const cur = QThread::currentThread();
                QCoreApplication* const app = QCoreApplication::instance();
                QThread* const mainTh = app ? app->thread() : nullptr;
                if (!app)
                    fprintf(stderr,
                            "[ChildProcessRunner][moveToThread-diag] QCoreApplication::instance() is null "
                            "(warning likely during QGuiApplication startup)\n");
                fprintf(stderr,
                        "[ChildProcessRunner][moveToThread-diag] curThread=%p mainGuiThread=%p callerOnMainThread=%d\n",
                        static_cast<void*>(cur), static_cast<void*>(mainTh),
                        (cur && mainTh && cur == mainTh) ? 1 : 0);
#ifdef Q_OS_WIN
                fprintf(stderr, "[ChildProcessRunner][moveToThread-diag] winCurrentThreadId=%lu\n",
                        static_cast<unsigned long>(GetCurrentThreadId()));
#endif
                fprintf(stderr,
                        "[ChildProcessRunner][moveToThread-diag] tip: set MSHOST_QML_IMPORT_TRACE=1 for import trace; "
                        "MSHOST_QT_LOGGING_RULES=qt.qml.*=true for verbose QML logs (very noisy)\n");
                fflush(stderr);
            } else {
                fflush(stderr);
            }
        }
    }
    if (g_prevChildQtMsg)
        g_prevChildQtMsg(type, ctx, msg);
    else
        qt_message_output(type, ctx, msg);
}

static void installChildProcessRunnerQtLogger(const QString& processName)
{
    if (g_prevChildQtMsg)
        return;
    g_childQtMsgProcUtf8 = processName.toUtf8();
    g_prevChildQtMsg = qInstallMessageHandler(childRunnerQtMessageHandler);
}

static void uninstallChildProcessRunnerQtLogger()
{
    if (!g_prevChildQtMsg)
        return;
    qInstallMessageHandler(g_prevChildQtMsg);
    g_prevChildQtMsg = nullptr;
    g_childQtMsgProcUtf8.clear();
}

/** Program Files 安装目录通常不可写；数据库落到 AppData 避免 primary-host 无法初始化 UI。 */
static QString resolveWritableDbDirectory()
{
    const QString appDir = QCoreApplication::applicationDirPath();
    const QString localDb = appDir + QStringLiteral("/db");
    auto canWriteDir = [](const QString& dirPath) -> bool {
        QDir dir(dirPath);
        if (!dir.exists() && !QDir().mkpath(dirPath))
            return false;
        const QString probe = dirPath + QStringLiteral("/.write_probe");
        QFile probeFile(probe);
        if (!probeFile.open(QIODevice::WriteOnly))
            return false;
        probeFile.remove();
        return true;
    };
    if (canWriteDir(localDb))
        return localDb;
    const QString fallback = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
        + QStringLiteral("/db");
    if (!fallback.isEmpty() && canWriteDir(fallback)) {
        Logger_WarnM("system", "ChildProcessRunner",
                     "Using writable db dir %s (install dir not writable: %s)",
                     qPrintable(fallback), qPrintable(localDb));
        return fallback;
    }
    return localDb;
}

static void logQmlContextObjectAffinity(const char* processUtf8, const char* label, QObject* o)
{
    if (!o) {
        fprintf(stderr, "[ChildProcessRunner][ctx-affinity] proc=%s %s=nullptr\n", processUtf8, label);
        fflush(stderr);
        return;
    }
    QObject* par = o->parent();
    fprintf(stderr,
            "[ChildProcessRunner][ctx-affinity] proc=%s %s ptr=%p class=%s parent=%p parentClass=%s "
            "objThread=%p mainThread=%p sameAsMain=%d\n",
            processUtf8, label, static_cast<void*>(o), o->metaObject()->className(),
            static_cast<void*>(par),
            par ? par->metaObject()->className() : "(none)",
            static_cast<void*>(o->thread()), static_cast<void*>(QThread::currentThread()),
            (o->thread() == QThread::currentThread()) ? 1 : 0);
    fflush(stderr);
}

void installDaemonChildQtMessageHandler(const QString& processName)
{
    installChildProcessRunnerQtLogger(processName);
}

void uninstallDaemonChildQtMessageHandler()
{
    uninstallChildProcessRunnerQtLogger();
}

ChildProcessRunner::ChildProcessRunner(const QString& processName, const ProcessConfigDef& config, QObject* parent)
    : QObject(parent)
    , m_processName(processName)
    , m_config(config)
    , m_ipcClient(nullptr)
    , m_heartbeatTimer(new QTimer(this))
{
}

ChildProcessRunner::~ChildProcessRunner()
{
    stop();
}

bool ChildProcessRunner::start()
{
    qint64 pid = QCoreApplication::applicationPid();
    ChildProcessPidFile::writePid(m_processName, pid);

    if (isDaemonSelfProcessConfig(m_config)) {
        Logger_WarnM("system", "ChildProcessRunner", "Cannot run daemon self process as --child: %s",
                     qPrintable(m_processName));
        ChildProcessPidFile::removePid(m_processName);
        return false;
    }

    const bool standalone = qEnvironmentVariableIntValue("MSHOST_CHILD_STANDALONE") == 1;
    if (standalone) {
        fprintf(stderr,
                "[ChildProcessRunner] MSHOST_CHILD_STANDALONE=1: skipping daemon IPC (heartbeat/UI visibility from supervisor "
                "disabled; dev-only).\n");
        fflush(stderr);
    } else {
        m_ipcClient = new DaemonIpcClient(m_processName, this);
        connect(m_ipcClient, &DaemonIpcClient::connected, this, &ChildProcessRunner::onConnected);
        connect(m_ipcClient, &DaemonIpcClient::disconnected, this, &ChildProcessRunner::onDisconnected);
        connect(m_ipcClient, &DaemonIpcClient::messageReceived, this, &ChildProcessRunner::onDaemonIpcMessage);

        if (!m_ipcClient->connectToDaemon()) {
            Logger_WarnM("system", "ChildProcessRunner", "Failed to connect to daemon");
            const bool requireIpc = qEnvironmentVariableIntValue("MSHOST_CHILD_REQUIRE_DAEMON_IPC") == 1;
            if (requireIpc) {
                fprintf(stderr,
                        "\n[ChildProcessRunner] FAILED daemon IPC and MSHOST_CHILD_REQUIRE_DAEMON_IPC=1 — exiting.\n"
                        "  Start full ecws-daemon (supervisor) first, or unset that env to allow standalone fallback.\n\n");
                fflush(stderr);
                delete m_ipcClient;
                m_ipcClient = nullptr;
                ChildProcessPidFile::removePid(m_processName);
                return false;
            }
            fprintf(stderr,
                    "\n[ChildProcessRunner] Daemon IPC not available — **standalone dev fallback** (no supervisor, no "
                    "heartbeat).\n"
                    "  QML still loads from processes.json `parameter` (e.g. qtbase|Main).\n"
                    "  For real integration, start the full app first; optional explicit skip: MSHOST_CHILD_STANDALONE=1\n"
                    "  Stricter exit on IPC loss: MSHOST_CHILD_REQUIRE_DAEMON_IPC=1\n\n");
            fflush(stderr);
            delete m_ipcClient;
            m_ipcClient = nullptr;
        }
    }

    m_heartbeatTimer->setInterval(2000);  // 心跳间隔 2 秒
    if (m_ipcClient)
        connect(m_heartbeatTimer, &QTimer::timeout, this, &ChildProcessRunner::sendHeartbeat);

    if (!bootstrapUi()) {
        Logger_WarnM("system", "ChildProcessRunner", "UI bootstrap failed for %s", qPrintable(m_processName));
        Logger_Flush();
        ChildProcessPidFile::removePid(m_processName);
        return false;
    }

    return true;
}

void ChildProcessRunner::stop()
{
    fprintf(stderr, "[ChildProcessRunner] stop begin process=%s pid=%lld\n",
            qPrintable(m_processName), static_cast<long long>(QCoreApplication::applicationPid()));
    fflush(stderr);
    uninstallDaemonChildQtMessageHandler();
    if (m_heartbeatTimer) {
        m_heartbeatTimer->stop();
    }
    if (m_ipcClient) {
        m_ipcClient->disconnectFromDaemon();
        m_ipcClient = nullptr;
    }
    ChildProcessPidFile::removePid(m_processName);
    delete m_appI18n;
    m_appI18n = nullptr;
    delete m_daemonShutdown;
    m_daemonShutdown = nullptr;
    if (m_workbenchPlugins)
        m_workbenchPlugins->setQmlEngine(nullptr);
    if (m_qmlEngine) {
        fprintf(stderr, "[ChildProcessRunner] stop deleting QQmlApplicationEngine process=%s\n",
                qPrintable(m_processName));
        fflush(stderr);
        delete m_qmlEngine;
        m_qmlEngine = nullptr;
    }
    m_helpPdfContext.reset();
    m_bentchtopServices.reset();
    m_qtBaseDb.reset();
    m_qtBaseBrand.reset();
    m_menuCatalog.reset();
    fprintf(stderr, "[ChildProcessRunner] stop end process=%s\n", qPrintable(m_processName));
    fflush(stderr);
}

void ChildProcessRunner::onConnected()
{
    registerWithDaemon();
    m_heartbeatTimer->start();
    Logger_InfoM("system", "ChildProcessRunner", "Connected and registered as %s", qPrintable(m_processName));
}

void ChildProcessRunner::onDisconnected()
{
    m_heartbeatTimer->stop();
    Logger_WarnM("system", "ChildProcessRunner", "Disconnected from daemon");
    emit finished();
}

void ChildProcessRunner::sendHeartbeat()
{
    if (m_ipcClient) {
        m_ipcClient->sendHeartbeat();
    }
}

void ChildProcessRunner::onDaemonIpcMessage(const IPCMessage& message)
{
    if (message.messageType != MessageType::UiVisibility)
        return;
    const bool visible = message.payload.value(QStringLiteral("visible")).toBool(true);
    Logger_InfoM("system", "ChildProcessRunner", "UiVisibility received process=%s visible=%d",
                 qPrintable(m_processName), visible ? 1 : 0);
    if (!m_qmlEngine || m_qmlEngine->rootObjects().isEmpty())
        return;
    QObject* root = m_qmlEngine->rootObjects().first();
    // windowVisible 仅用于冷启动默认显隐；运行时需允许 daemon 动态显示/隐藏窗口
    const bool finalVisible = visible;
    if (auto* w = qobject_cast<QQuickWindow*>(root)) {
        if (finalVisible) {
            w->showNormal();
            w->raise();
            w->requestActivate();
#ifdef Q_OS_WIN
            if (WId wid = w->winId()) {
                HWND h = reinterpret_cast<HWND>(wid);
                if (h)
                    SetForegroundWindow(h);
            }
#endif
        } else {
            w->setVisible(false);
        }
    } else if (root) {
        root->setProperty("visible", finalVisible);
    }
}

void ChildProcessRunner::registerWithDaemon()
{
    if (m_ipcClient) {
        m_ipcClient->sendRegister(m_processName, QCoreApplication::applicationPid());
    }
}

static void dumpQmlImportPathsToStderr(QQmlApplicationEngine* engine, const QString& tag)
{
    if (!engine)
        return;
    const QStringList paths = engine->importPathList();
    fprintf(stderr, "[ChildProcessRunner][%s] qml importPathList count=%d\n",
            qPrintable(tag), static_cast<int>(paths.size()));
    for (int i = 0; i < paths.size(); ++i) {
        fprintf(stderr, "  importPath[%d]=%s\n", i, qPrintable(paths.at(i)));
    }
    fflush(stderr);
}

static void inspectQmlModuleDeployment(const QString& appDir, const QString& moduleUri)
{
    const QString relPathByUri = QString(moduleUri).replace(QLatin1Char('.'), QLatin1Char('/'));
    const QString moduleDirPath = appDir + QLatin1Char('/') + relPathByUri;
    const QString qmldirPath = moduleDirPath + QLatin1String("/qmldir");
    const QFileInfo moduleDirInfo(moduleDirPath);
    const QFileInfo qmldirInfo(qmldirPath);
    const QString dotLiteralModuleDirPath = appDir + QLatin1Char('/') + moduleUri;
    const QString dotLiteralQmldirPath = dotLiteralModuleDirPath + QLatin1String("/qmldir");
    const QFileInfo dotLiteralModuleDirInfo(dotLiteralModuleDirPath);
    const QFileInfo dotLiteralQmldirInfo(dotLiteralQmldirPath);

    fprintf(stderr,
            "[ChildProcessRunner][deploy-check] module=%s moduleDir(by-uri)=%s exists=%d qmldir=%s exists=%d\n",
            qPrintable(moduleUri),
            qPrintable(moduleDirPath),
            moduleDirInfo.exists() ? 1 : 0,
            qPrintable(qmldirPath),
            qmldirInfo.exists() ? 1 : 0);
    fprintf(stderr,
            "[ChildProcessRunner][deploy-check] moduleDir(dot-literal)=%s exists=%d qmldir=%s exists=%d\n",
            qPrintable(dotLiteralModuleDirPath),
            dotLiteralModuleDirInfo.exists() ? 1 : 0,
            qPrintable(dotLiteralQmldirPath),
            dotLiteralQmldirInfo.exists() ? 1 : 0);

    QStringList declaredPlugins;
    QStringList qmldirRawLines;
    if (qmldirInfo.exists() && qmldirInfo.isFile()) {
        QFile f(qmldirPath);
        if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
            int lineNo = 0;
            while (!f.atEnd()) {
                const QString rawLine = QString::fromUtf8(f.readLine());
                ++lineNo;
                qmldirRawLines << rawLine;
                const QString line = rawLine.trimmed();
                if (line.isEmpty() || line.startsWith(QLatin1Char('#')))
                    continue;
                if (line.startsWith(QLatin1String("plugin ")) || line.startsWith(QLatin1String("optional plugin "))) {
                    const QStringList parts = line.split(QRegularExpression(QStringLiteral("\\s+")),
                                                         Qt::SkipEmptyParts);
                    // "plugin <name>" or "optional plugin <name>"
                    if (parts.size() >= 2 && parts.at(0) == QLatin1String("plugin")) {
                        declaredPlugins << parts.at(1);
                    } else if (parts.size() >= 3 && parts.at(0) == QLatin1String("optional") && parts.at(1) == QLatin1String("plugin")) {
                        declaredPlugins << parts.at(2);
                    }
                }
            }
            f.close();
        } else {
            fprintf(stderr,
                    "[ChildProcessRunner][deploy-check] failed to open qmldir: %s\n",
                    qPrintable(qmldirPath));
        }
    }

    if (declaredPlugins.isEmpty()) {
        fprintf(stderr, "[ChildProcessRunner][deploy-check] qmldir plugin declarations: <none>\n");
    } else {
        fprintf(stderr, "[ChildProcessRunner][deploy-check] qmldir plugin declarations count=%d\n",
                static_cast<int>(declaredPlugins.size()));
        for (int i = 0; i < declaredPlugins.size(); ++i) {
            fprintf(stderr, "  declaredPlugin[%d]=%s\n", i, qPrintable(declaredPlugins.at(i)));
        }
    }

    fprintf(stderr, "[ChildProcessRunner][deploy-check] qmldir raw lines count=%d\n",
            static_cast<int>(qmldirRawLines.size()));
    for (int i = 0; i < qmldirRawLines.size(); ++i) {
        QString ln = qmldirRawLines.at(i);
        ln.replace(QLatin1Char('\r'), QString());
        ln.replace(QLatin1Char('\n'), QString());
        fprintf(stderr, "  qmldir[%d]=%s\n", i + 1, qPrintable(ln));
    }

    QDir moduleDir(moduleDirPath);
    const QStringList dlls = moduleDir.entryList(QStringList() << QStringLiteral("*plugin*.dll"),
                                                 QDir::Files | QDir::Readable,
                                                 QDir::Name);
    fprintf(stderr, "[ChildProcessRunner][deploy-check] plugin dll candidates count=%d\n",
            static_cast<int>(dlls.size()));
    for (int i = 0; i < dlls.size(); ++i) {
        fprintf(stderr, "  pluginDll[%d]=%s\n", i, qPrintable(moduleDir.absoluteFilePath(dlls.at(i))));
    }

    for (const QString& pluginName : declaredPlugins) {
        bool matched = false;
        const QString lowName = pluginName.toLower();
        for (const QString& dll : dlls) {
            if (dll.toLower().contains(lowName)) {
                matched = true;
                break;
            }
        }
        fprintf(stderr,
                "[ChildProcessRunner][deploy-check] plugin '%s' match dll by name=%d\n",
                qPrintable(pluginName), matched ? 1 : 0);
    }

    // Loading QQmlEngineExtensionPlugin here mutates plugin lifecycle before QQmlApplicationEngine.
    // Keep this as an opt-in crash diagnostic only.
    if (qEnvironmentVariableIntValue("MSHOST_QML_PLUGIN_PROBE") == 1) {
        for (const QString& dllFileName : dlls) {
            const QString dllAbsPath = moduleDir.absoluteFilePath(dllFileName);
            QPluginLoader loader(dllAbsPath);
            const QJsonObject md = loader.metaData();
            const QByteArray mdJson = QJsonDocument(md).toJson(QJsonDocument::Compact);
            fprintf(stderr, "[ChildProcessRunner][deploy-check] probe plugin dll=%s\n",
                    qPrintable(dllAbsPath));
            fprintf(stderr, "  metaData=%s\n", mdJson.isEmpty() ? "{}" : mdJson.constData());

            const bool loaded = loader.load();
            fprintf(stderr, "  load()=%d errorString=%s\n", loaded ? 1 : 0, qPrintable(loader.errorString()));
            if (loaded) {
                QObject* inst = loader.instance();
                fprintf(stderr, "  instance=%p instanceError=%s\n",
                        static_cast<void*>(inst), qPrintable(loader.errorString()));
                loader.unload();
            }
        }
    }
    fflush(stderr);
}

bool ChildProcessRunner::bootstrapUi()
{
    fprintf(stderr, "[ChildProcessRunner] bootstrapUi begin process=%s parameter=%s windowVisible=%d\n",
            qPrintable(m_processName),
            qPrintable(m_config.parameter),
            m_config.windowVisible ? 1 : 0);
    fflush(stderr);

    const QString param = m_config.parameter.trimmed();
    if (!param.isEmpty() && param.contains(QLatin1Char('|'))) {
        const bool ok = startQmlShell(param);
        fprintf(stderr, "[ChildProcessRunner] bootstrapUi end process=%s mode=qml ok=%d\n",
                qPrintable(m_processName), ok ? 1 : 0);
        fflush(stderr);
        return ok;
    }
    fprintf(stderr, "[ChildProcessRunner] bootstrapUi end process=%s mode=none ok=1\n",
            qPrintable(m_processName));
    fflush(stderr);
    return true;
}

bool ChildProcessRunner::startQmlShell(const QString& param)
{
    const int sep = param.indexOf(QLatin1Char('|'));
    QString uri = param.left(sep).trimmed();
    QString mainName = param.mid(sep + 1).trimmed();
    if (uri.isEmpty() || mainName.isEmpty()) {
        Logger_WarnM("system", "ChildProcessRunner", "Invalid parameter (expected ModuleUri|Main): %s", qPrintable(param));
        return false;
    }
    const bool isPrimaryRole = (m_config.processRole.compare(QStringLiteral("primary"), Qt::CaseInsensitive) == 0)
                               || (m_processName.compare(QStringLiteral("primary-host"), Qt::CaseInsensitive) == 0);
    const bool needsPrimaryRuntimeContext = (uri == QLatin1String("qtbase")) || isPrimaryRole;

    QCoreApplication::instance()->setProperty("child.parameter", m_config.parameter);
    fprintf(stderr, "[ChildProcessRunner] startQmlShell process=%s moduleUri=%s main=%s rawParam=%s\n",
            qPrintable(m_processName), qPrintable(uri), qPrintable(mainName), qPrintable(param));
    fflush(stderr);

    const QByteArray procUtf8 = m_processName.toUtf8();
    const char* procC = procUtf8.constData();
    installChildProcessRunnerQtLogger(m_processName);
    fprintf(stderr,
            "[ChildProcessRunner][lifecycle] proc=%s pid=%lld mainThread=%p (Qt warn filter installed)\n",
            procC, static_cast<long long>(QCoreApplication::applicationPid()),
            static_cast<void*>(QThread::currentThread()));
    fflush(stderr);

    QQuickStyle::setStyle(QStringLiteral("Basic"));
    ec_host::registerPlatformResources();

    /* 引擎勿挂 ChildProcessRunner 为父：减少 Qt Quick 内部对带父对象做线程调整的警告风险 */
    m_qmlEngine = new QQmlApplicationEngine(nullptr);
    fprintf(stderr,
            "[ChildProcessRunner][ctx-affinity] proc=%s QQmlApplicationEngine ptr=%p parent=%p parentClass=%s thread=%p\n",
            procC, static_cast<void*>(m_qmlEngine), static_cast<void*>(m_qmlEngine->parent()),
            m_qmlEngine->parent() ? m_qmlEngine->parent()->metaObject()->className() : "(none)",
            static_cast<void*>(m_qmlEngine->thread()));
    fflush(stderr);
    m_qmlEngine->outputWarningsToStandardError();
    if (!m_config.windowVisible) {
        QVariantMap initProps;
        initProps.insert(QStringLiteral("visible"), false);
        m_qmlEngine->setInitialProperties(initProps);
    }
    const QString appDir = QCoreApplication::applicationDirPath();
    inspectQmlModuleDeployment(appDir, uri);
    if (needsPrimaryRuntimeContext)
        inspectQmlModuleDeployment(appDir, QStringLiteral("Ms.EIS"));
    m_qmlEngine->addImportPath(appDir);
    m_qmlEngine->addImportPath(appDir + QStringLiteral("/qml"));
    m_qmlEngine->addImportPath(appDir + QStringLiteral("/Ms"));
    // 已安装 Qt 的 QML（Controls 等）
    m_qmlEngine->addImportPath(QLibraryInfo::path(QLibraryInfo::QmlImportsPath));
    dumpQmlImportPathsToStderr(m_qmlEngine, QStringLiteral("before-load"));

    QObject::connect(
        m_qmlEngine, &QQmlEngine::warnings, m_qmlEngine,
        [uri, mainName](const QList<QQmlError>& warnings) {
            fprintf(stderr, "[ChildProcessRunner] QQmlEngine::warnings module=%s main=%s count=%d\n",
                    qPrintable(uri), qPrintable(mainName), static_cast<int>(warnings.size()));
            for (const QQmlError& w : warnings) {
                fprintf(stderr, "  [QML-WARN] %s\n", qPrintable(w.toString()));
            }
            fflush(stderr);
        },
        Qt::DirectConnection);

    // Preflight probe for Ms.EquipmentConnection entry QML before loadFromModule.
    // This helps capture import/type errors even if loadFromModule later hangs/crashes.
    if (uri == QLatin1String("Ms.EquipmentConnection")) {
        const QUrl probeUrl = QUrl::fromLocalFile(
            appDir + QStringLiteral("/Ms/EquipmentConnection/qml/ChildWindow.qml"));
        QQmlComponent probe(m_qmlEngine, probeUrl, QQmlComponent::PreferSynchronous);
        const QQmlComponent::Status st = probe.status();
        const char* stName = "Unknown";
        switch (st) {
        case QQmlComponent::Null: stName = "Null"; break;
        case QQmlComponent::Ready: stName = "Ready"; break;
        case QQmlComponent::Loading: stName = "Loading"; break;
        case QQmlComponent::Error: stName = "Error"; break;
        }
        fprintf(stderr, "[ChildProcessRunner][preflight] QQmlComponent url=%s status=%s(%d)\n",
                qPrintable(probeUrl.toString()), stName, static_cast<int>(st));
        const QList<QQmlError> probeErrors = probe.errors();
        fprintf(stderr, "[ChildProcessRunner][preflight] QQmlComponent errors count=%d\n",
                static_cast<int>(probeErrors.size()));
        for (const QQmlError& e : probeErrors) {
            fprintf(stderr, "  [PRELOAD-ERR] %s\n", qPrintable(e.toString()));
        }
        fflush(stderr);
    }

    if (needsPrimaryRuntimeContext) {
        m_qtBaseDb = std::make_unique<DatabaseManager>();
        const QString configRoot = appDir + QStringLiteral("/config");
        m_bentchtopServices = std::make_unique<BentchtopShellServices>();
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
        const QString dbPath = ec_host::bentchtop::resolveOverlayDbPath(appDir);
        const auto boot = ec_host::bentchtop::bootstrapPrimaryRuntime(
            *m_bentchtopServices, *m_qtBaseDb, appDir, dbPath);
        if (!boot.ok) {
            Logger_ErrorM("system", "ChildProcessRunner", "Primary runtime bootstrap failed: %s",
                          qPrintable(boot.errorMessage));
            fprintf(stderr, "[ChildProcessRunner] FATAL: %s\n", qPrintable(boot.errorMessage));
            fflush(stderr);
            return false;
        }
        m_qtBaseDb->applyLogDirectoryFromDatabase(true);
#else
        if (m_bentchtopServices->initialize(configRoot)) {
            m_qtBaseDb->setSystemSettingsService(m_bentchtopServices->systemSettings());
            m_qtBaseDb->setInstrumentControlService(m_bentchtopServices->instrumentControl());
        }
        QString dbDir = resolveWritableDbDirectory();
        QString dbPath = dbDir + QLatin1String("/qtbase.db");
        if (m_qtBaseDb->openDatabase(dbPath)) {
            if (!m_qtBaseDb->initSchema())
                Logger_WarnM("system", "ChildProcessRunner", "%s", qPrintable(QStringLiteral("qt-base schema init failed")));
            m_qtBaseDb->applyLogDirectoryFromDatabase(true);
        } else {
            Logger_WarnM("system", "ChildProcessRunner", "failed to open qt-base db at %s", qPrintable(dbPath));
        }
#endif
        m_qtBaseBrand = std::make_unique<BrandConfig>();
        QString brandPath = appDir + QLatin1String("/config/brand-config.json");
        if (!m_qtBaseBrand->loadFromFile(brandPath))
            Logger_InfoM("system", "ChildProcessRunner", "BrandConfig using defaults (no file at %s)", qPrintable(brandPath));
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("databaseManager"), m_qtBaseDb.get());
        QQmlEngine::setObjectOwnership(m_qtBaseDb.get(), QQmlEngine::CppOwnership);
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("brandConfig"), m_qtBaseBrand.get());
        QQmlEngine::setObjectOwnership(m_qtBaseBrand.get(), QQmlEngine::CppOwnership);
        m_daemonShutdown = new DaemonShutdownIpc(nullptr);
        QQmlEngine::setObjectOwnership(m_daemonShutdown, QQmlEngine::CppOwnership);
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("daemonShell"), m_daemonShutdown);

        m_idleSession = std::make_unique<IdleSessionController>();
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("idleSession"), m_idleSession.get());
        QQmlEngine::setObjectOwnership(m_idleSession.get(), QQmlEngine::CppOwnership);

        m_dataStoragePathCheck = std::make_unique<DataStoragePathChecker>(m_qtBaseDb.get());
        m_dataStoragePathCheck->refresh();
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("dataStoragePathCheck"), m_dataStoragePathCheck.get());
        QQmlEngine::setObjectOwnership(m_dataStoragePathCheck.get(), QQmlEngine::CppOwnership);
        fprintf(stderr, "[qt-base] ChildProcessRunner: dataStoragePathCheck on rootContext (parity with qt-base main.cpp)\n");
        fflush(stderr);

        m_hostSession = std::make_unique<HostSession>(m_qtBaseDb.get(), nullptr);
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("hostSession"), m_hostSession.get());
        QQmlEngine::setObjectOwnership(m_hostSession.get(), QQmlEngine::CppOwnership);
        fprintf(stderr, "[qt-base] ChildProcessRunner: hostSession on rootContext\n");
        fflush(stderr);

        // 与 qt-base main.cpp 一致：供 QML 拼接运行目录下的资源路径（如帮助文档）。
        m_qmlEngine->rootContext()->setContextProperty(
            QStringLiteral("msApplicationDirUrl"),
            QUrl::fromLocalFile(appDir + QLatin1Char('/')).toString());

        m_workbenchPlugins = std::make_unique<WorkbenchModuleHost>(nullptr);
        m_menuCatalog = std::make_unique<MenuCatalogModel>(nullptr);
        m_menuCatalog->setWorkbenchHost(m_workbenchPlugins.get());
        m_menuCatalog->setDatabaseManager(m_qtBaseDb.get());
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("workbenchPlugins"), m_workbenchPlugins.get());
        QQmlEngine::setObjectOwnership(m_workbenchPlugins.get(), QQmlEngine::CppOwnership);
        m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("menuCatalog"), m_menuCatalog.get());
        QQmlEngine::setObjectOwnership(m_menuCatalog.get(), QQmlEngine::CppOwnership);
        m_workbenchPlugins->setQmlEngine(m_qmlEngine);
        m_workbenchPlugins->reloadFromManifest();

        m_shellBackends = std::make_unique<ec_host::shell::EcHostShellBackends>(nullptr);
        const QString shellConfigRoot = m_bentchtopServices->configRoot().isEmpty()
            ? (appDir + QStringLiteral("/config"))
            : m_bentchtopServices->configRoot();
        fprintf(stderr, "[ChildProcessRunner] shellBackends configRoot=%s bentchtopServices.configRoot=%s\n",
                qPrintable(shellConfigRoot), qPrintable(m_bentchtopServices->configRoot()));
        fflush(stderr);
        m_shellBackends->initialize(m_bentchtopServices.get(), m_qtBaseDb.get(), shellConfigRoot);
        m_shellBackends->registerContextProperties(m_qmlEngine->rootContext());
        m_menuCatalog->setShellBackends(m_shellBackends.get());
        m_menuCatalog->rebuild();
        QObject::connect(m_workbenchPlugins.get(), &WorkbenchModuleHost::pluginsChanged, m_menuCatalog.get(), &MenuCatalogModel::rebuild);

        fprintf(stderr, "[qt-base] ChildProcessRunner: WorkbenchModuleHost + idleSession wired (same as qt-base main.cpp)\n");
        fflush(stderr);
        logQmlContextObjectAffinity(procC, "databaseManager", m_qtBaseDb.get());
        logQmlContextObjectAffinity(procC, "brandConfig", m_qtBaseBrand.get());
        logQmlContextObjectAffinity(procC, "daemonShell", m_daemonShutdown);
        logQmlContextObjectAffinity(procC, "idleSession", m_idleSession.get());
        logQmlContextObjectAffinity(procC, "dataStoragePathCheck", m_dataStoragePathCheck.get());
        logQmlContextObjectAffinity(procC, "hostSession", m_hostSession.get());
        logQmlContextObjectAffinity(procC, "workbenchPlugins", m_workbenchPlugins.get());
        logQmlContextObjectAffinity(procC, "menuCatalog", m_menuCatalog.get());

        m_helpPdfContext = std::make_unique<HelpPdfContext>();
        m_helpPdfContext->attachToEngine(m_qmlEngine);
    }

    QString locale = AppI18n::resolvedLocale();
    if (needsPrimaryRuntimeContext && m_qtBaseDb)
        locale = AppI18n::effectiveLocaleForQtBaseDatabase(m_qtBaseDb.get());
    AppI18n::installTranslators(QCoreApplication::instance(), locale);

    m_appI18n = new AppI18nController(m_qmlEngine, nullptr);
    QQmlEngine::setObjectOwnership(m_appI18n, QQmlEngine::CppOwnership);
    m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("appI18n"), m_appI18n);
    logQmlContextObjectAffinity(procC, "appI18n", m_appI18n);

    bool objectCreatedSignalFired = false;
    QObject::connect(
        m_qmlEngine, &QQmlApplicationEngine::objectCreated, m_qmlEngine,
        [&objectCreatedSignalFired, uri, mainName](QObject* obj, const QUrl& objUrl) {
            objectCreatedSignalFired = true;
            fprintf(stderr,
                    "[ChildProcessRunner] objectCreated module=%s main=%s obj=%p url=%s\n",
                    qPrintable(uri), qPrintable(mainName), static_cast<void*>(obj),
                    qPrintable(objUrl.toString()));
            if (!obj)
                Logger_WarnM("system", "ChildProcessRunner", "Failed to load QML from %s module %s %s",
                    qPrintable(objUrl.toString()), qPrintable(uri), qPrintable(mainName));
            fflush(stderr);
        },
        Qt::QueuedConnection);

    fprintf(stderr, "[ChildProcessRunner] loadFromModule begin module=%s main=%s thread=%p\n",
            qPrintable(uri), qPrintable(mainName), static_cast<void*>(QThread::currentThread()));
    fflush(stderr);
    m_qmlEngine->loadFromModule(uri, mainName);
    const QList<QObject*> roots = m_qmlEngine->rootObjects();
    fprintf(stderr,
            "[ChildProcessRunner] loadFromModule end module=%s main=%s objectCreatedFired=%d rootObjects=%d\n",
            qPrintable(uri), qPrintable(mainName), objectCreatedSignalFired ? 1 : 0,
            static_cast<int>(roots.size()));
    for (int i = 0; i < roots.size(); ++i) {
        QObject* obj = roots.at(i);
        fprintf(stderr, "  root[%d]=%p class=%s objectName=%s\n",
                i, static_cast<void*>(obj),
                obj ? obj->metaObject()->className() : "null",
                obj ? qPrintable(obj->objectName()) : "null");
    }
    fflush(stderr);
    if (roots.isEmpty()) {
        Logger_WarnM("system", "ChildProcessRunner", "loadFromModule produced no root objects: %s %s",
            qPrintable(uri), qPrintable(mainName));
        fprintf(stderr,
                "[ChildProcessRunner] loadFromModule(%s, %s): no root objects. appDir=%s\n"
                "  Tip: ensure Ms/<Module>/ qmldir + *plugin*.dll are beside the exe; see stderr above for QML warnings.\n",
                qPrintable(uri), qPrintable(mainName), qPrintable(QCoreApplication::applicationDirPath()));
        fflush(stderr);
        return false;
    }

    QObject* root = roots.first();
    if (auto* w = qobject_cast<QQuickWindow*>(root)) {
        if (m_config.windowVisible) {
            if (uri == QLatin1String("Ms.PrimaryUI")) {
                fprintf(stderr, "[ChildProcessRunner] PrimaryUI visibility controlled by QML Main.applyWindowMode\n");
                fflush(stderr);
            } else {
                QTimer::singleShot(0, w, [w]() {
                    w->showMaximized();
                    w->raise();
                    w->requestActivate();
#ifdef Q_OS_WIN
                    if (WId wid = w->winId()) {
                        HWND h = reinterpret_cast<HWND>(wid);
                        if (h)
                            SetForegroundWindow(h);
                    }
#endif
                });
            }
        } else {
            w->setVisible(false);
        }
    } else if (root) {
        root->setProperty("visible", m_config.windowVisible);
    }

    Logger_InfoM("system", "ChildProcessRunner", "QML shell loaded OK: %s %s rootMetaObject: %s",
        qPrintable(uri), qPrintable(mainName), root ? root->metaObject()->className() : "null");

    if (uri == QLatin1String("Ms.PrimaryUI")
        && qEnvironmentVariableIntValue("MSHOST_DIAG_FORCE_MAIN") == 1) {
        fprintf(stderr,
                "[ChildProcessRunner][diag] MSHOST_DIAG_FORCE_MAIN=1: will set appFlow=2 in 3s (skip login UI)\n");
        fflush(stderr);
        QTimer::singleShot(3000, root, [root]() {
            fprintf(stderr, "[ChildProcessRunner][diag] forcing appFlow=2 on root %p\n",
                    static_cast<void*>(root));
            fflush(stderr);
            root->setProperty("appFlow", 2);
        });
    }

    return true;
}
