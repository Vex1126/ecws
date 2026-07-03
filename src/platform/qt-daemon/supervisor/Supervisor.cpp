#include "Supervisor.h"
#include "SupervisorQmlBridge.h"
#include "SupervisorContext.h"
#include "config/ProcessConfigDef.h"
#include "config/ProcessConfigMapping.h"
#include "config/ConfigLoader.h"
#include "config/DaemonIdentityLoader.h"
#include "utils/ChildProcessPidFile.h"
#include "fsm/SupervisorFSM.h"
#include "fsm/Events.h"
#include "heartbeat/HeartbeatServer.h"
#include "heartbeat/HeartbeatTracker.h"
#include "heartbeat/HeartbeatPolicy.h"
#include "heartbeat/HeartbeatTypes.h"
#include "ipc/DaemonIpcServer.h"
#include "ui/ConnectionStatusModel.h"
#include "monitor/SystemMonitor.h"
#include "monitor/ProcessMonitor.h"
#include "monitor/HealthReport.h"
#include "registry/ProcessRegistry.h"
#include "log/DaemonLogger.h"
#include "log/AuditLog.h"
#include "utils/ProcessLock.h"
#include "utils/ProcessWindowVisibility.h"
#include "ipc/MessageDef.h"
#include <QCoreApplication>
#include <QStringList>
#include <QStandardPaths>
#include <QDateTime>
#include <QFileInfo>
#include <QFile>
#include <QRegularExpression>
#include <QTimer>
#include <QThread>
#include "LoggerDll.h"
#include <algorithm>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QDir>
#include "i18n/AppI18n.h"
#include <QUrl>
#include <QQuickWindow>
#include <cstdio>
#ifdef Q_OS_WIN
#include <windows.h>
#include <tlhelp32.h>

namespace {
HANDLE openProcessQueryLimited(DWORD pid)
{
    HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE, FALSE, pid);
    if (h)
        return h;
    return OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
}
HANDLE openProcessTerminate(DWORD pid)
{
    /* 先试最小权限：部分环境下组合标志可能失败；PID 无效时一律返回 NULL + GetLastError */
    HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, pid);
    if (h)
        return h;
    h = OpenProcess(PROCESS_TERMINATE | PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    return h;
}
} // namespace
#else
#include <signal.h>
#include <unistd.h>
#include <unistd.h>
#include <QProcess>
#endif

namespace {
QString daemonExecutableCanonicalPath()
{
    return QFileInfo(QCoreApplication::applicationFilePath()).canonicalFilePath();
}

bool commandLineMatchesChild(const QString& cmd, const QString& childName)
{
    if (cmd.isEmpty())
        return false;
    const QString esc = QRegularExpression::escape(childName);
    const QRegularExpression re(
        QStringLiteral(R"((?:--child=%1)|(?:--child\s+%1))").arg(esc),
        QRegularExpression::CaseInsensitiveOption);
    return re.match(cmd).hasMatch();
}

#ifdef Q_OS_WIN
QString imagePathForPidWin(qint64 pid)
{
    HANDLE h = openProcessQueryLimited(static_cast<DWORD>(pid));
    if (!h)
        return {};
    wchar_t buf[32768];
    DWORD sz = 32768;
    if (!QueryFullProcessImageNameW(h, 0, buf, &sz)) {
        CloseHandle(h);
        return {};
    }
    CloseHandle(h);
    return QFileInfo(QString::fromWCharArray(buf)).canonicalFilePath();
}

QString readWindowsProcessCommandLine(qint64 pid)
{
    QProcess proc;
    proc.start(QStringLiteral("powershell"),
               QStringList{QStringLiteral("-NoProfile"), QStringLiteral("-NonInteractive"), QStringLiteral("-Command"),
                           QStringLiteral("(Get-CimInstance Win32_Process -Filter 'ProcessId = %1').CommandLine").arg(pid)});
    if (!proc.waitForFinished(3000))
        return {};
    return QString::fromUtf8(proc.readAllStandardOutput()).trimmed();
}
#else
QString readUnixProcessCommandLine(qint64 pid)
{
    QFile f(QStringLiteral("/proc/%1/cmdline").arg(pid));
    if (!f.open(QIODevice::ReadOnly))
        return {};
    const QByteArray raw = f.readAll();
    if (raw.isEmpty())
        return {};
    QStringList parts;
    int start = 0;
    for (int i = 0; i <= raw.size(); ++i) {
        if (i == raw.size() || raw[i] == '\0') {
            if (i > start)
                parts.append(QString::fromLocal8Bit(raw.constData() + start, i - start));
            start = i + 1;
        }
    }
    return parts.join(QLatin1Char(' '));
}

QString imagePathForPidUnix(qint64 pid)
{
    return QFileInfo(QStringLiteral("/proc/%1/exe").arg(pid)).canonicalFilePath();
}
#endif
} // namespace

Supervisor::Supervisor(QObject *parent)
    : QObject(parent)
    , m_context(nullptr)
    , m_fsm(nullptr)
    , m_lock(nullptr)
    , m_heartbeatPolicy(nullptr)
    , m_heartbeatTracker(nullptr)
    , m_heartbeatServer(nullptr)
    , m_ipcServer(nullptr)
    , m_systemMonitor(nullptr)
    , m_processMonitor(nullptr)
    , m_healthReport(nullptr)
    , m_registry(nullptr)
    , m_logger(nullptr)
    , m_auditLog(nullptr)
    , m_shuttingDown(false)
    , m_connectionStatusModel(nullptr)
    , m_performanceUpdateTimer(new QTimer(this))
    , m_qmlEngine(nullptr)
{
    // 进程配置从 JSON 加载，见 InitState
    // 配置性能监控定时器（仅master daemon使用）
    m_performanceUpdateTimer->setInterval(2000); // 每2秒更新一次
    connect(m_performanceUpdateTimer, &QTimer::timeout, this, &Supervisor::updateDaemonPerformance);
}

Supervisor::~Supervisor()
{
    try {
        /* 析构时事件循环已结束，必须同步拆掉引擎；运行期 teardown 用 destroyConnectionStatusQml() + deleteLater */
        teardownConnectionStatusQml(true);
        if (m_connectionStatusModel && m_connectionStatusModel->parent() == nullptr) {
            delete m_connectionStatusModel;
            m_connectionStatusModel = nullptr;
        }

        // 只有 master daemon 才停止所有进程
        // slave daemon 不应该停止其他进程
        if (m_context && m_context->isMasterDaemon()) {
            // 停止所有进程
            for (const auto& config : m_context->processConfigs()) {
                if (isDaemonSelfProcessName(config.name)) continue;
                try {
                    stopProcess(config.name);
                } catch (...) {
                    // 忽略停止进程时的异常，避免析构函数抛出异常
                    fprintf(stderr, "[DAEMON] Supervisor::~Supervisor: exception stopping process %s\n", 
                            config.name.toLocal8Bit().constData());
                    fflush(stderr);
                }
            }
        }

        if (m_lock) {
            try {
                m_lock->releaseLock();
            } catch (...) {
                // 忽略释放锁时的异常
                fprintf(stderr, "[DAEMON] Supervisor::~Supervisor: exception releasing lock\n");
                fflush(stderr);
            }
        }
    } catch (...) {
        // 析构函数中不应该抛出异常
        fprintf(stderr, "[DAEMON] Supervisor::~Supervisor: exception in destructor\n");
        fflush(stderr);
    }
}

bool Supervisor::initialize(bool showUi)
{
    // 日志由 LoggerDll 落盘；须保证 main 中已 Logger_BootstrapFromAppDir + Logger_InstallQtMessageHandler
    m_logger = new DaemonLogger(this);
    m_logger->initialize();
    m_logger->info("Daemon supervisor initializing...");

    m_auditLog = new AuditLog(this);
    QString auditPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/audit.log";
    m_auditLog->initialize(auditPath);

    // 尝试获取文件锁（identity 来自 supervisor.json / brand-config）
    const DaemonIdentity identity = DaemonIdentityLoader::loadFromAppDir();
    QString lockPath = QStandardPaths::writableLocation(QStandardPaths::TempLocation)
                       + QStringLiteral("/") + identity.lockFileBasename;
    m_lock = new ProcessLock(lockPath, this);
    
    bool isMaster = m_lock->tryLock();
    m_showUi = showUi;
    m_logger->info(isMaster ? "Running as master daemon" : "Running as slave daemon");

    // 创建上下文
    m_context = new SupervisorContext(this);
    m_context->setMasterDaemon(isMaster);
    m_context->setDaemonPid(QCoreApplication::applicationPid());

    // 提前加载 supervisor / processes 配置（InitState 会再次加载以保持兼容）
    {
        ConfigLoader loader;
        const QString configDir = ConfigLoader::defaultDaemonConfigDir();
        if (!loader.loadConfig(m_context->config(), configDir))
            m_context->config().loadDefaults();
        QList<ProcessConfigDef> processConfigs;
        if (loader.loadProcessConfigs(processConfigs, configDir))
            m_context->setProcessConfigs(processConfigs);
    }

    fprintf(stderr,
            "[DAEMON] initialize: pid=%lld role=%s showUi=%d mainThread=%p qAppThread=%p\n",
            static_cast<long long>(QCoreApplication::applicationPid()),
            isMaster ? "master" : "slave",
            m_showUi ? 1 : 0,
            static_cast<void*>(QThread::currentThread()),
            static_cast<void*>(qApp ? qApp->thread() : nullptr));
    fflush(stderr);

    // 初始化组件
    initializeComponents();

    // 设置连接
    setupConnections();

    if (isMaster) {
        // slave daemon 在 ActiveState 中按 processes.json 的 startupOrder/startupDelayMs 与 daemon-slave 条目调度

        // 启动状态机
        if (!m_fsm->start()) {
            m_logger->error("Failed to start FSM");
            return false;
        }

        // 启动性能监控定时器
        if (m_performanceUpdateTimer) {
            m_performanceUpdateTimer->start();
        }

        m_logger->info("Master daemon initialized successfully");
    } else {
        // slave：未拿到单实例锁，不启动 FSM，故无 primary-host / 主 UI；与已运行的 master 或残留锁有关
        fprintf(stderr,
                "[DAEMON] Running as SLAVE (no main UI, no primary-host/device-host). "
                "Only one ecws-daemon can be master; lock is %s\n"
                "  If you expected a window: close the other ecws-daemon.exe, or remove a stale lock file, then restart.\n",
                qPrintable(lockPath));
        fflush(stderr);
        // slave daemon：定期检查是否可以提升为 master
        fprintf(stderr, "[DAEMON] initialize: Setting up slave daemon check timer...\n");
        fflush(stderr);
        
        QTimer* checkTimer = new QTimer(this);
        connect(checkTimer, &QTimer::timeout, this, [this, checkTimer]() {
            try {
                if (m_lock && m_lock->tryLock()) {
                    fprintf(stderr, "[DAEMON] Slave checkTimer: Lock acquired! Promoting to master...\n");
                    fflush(stderr);
                    
                    if (!m_context) {
                        fprintf(stderr, "[DAEMON] Slave checkTimer: ERROR - m_context is null!\n");
                        fflush(stderr);
                        return;
                    }
                    
                    m_context->setMasterDaemon(true);
                    fprintf(stderr, "[DAEMON] Slave checkTimer: Context set to master\n");
                    fflush(stderr);
                    
                    if (m_logger) {
                        m_logger->info("Promoted to master daemon");
                    }
                    
                    if (m_auditLog) {
                        try {
                            m_auditLog->logEvent(AuditLog::SystemShutdown, "Slave daemon promoted to master");
                        } catch (...) {
                            fprintf(stderr, "[DAEMON] Slave checkTimer: exception in auditLog->logEvent\n");
                            fflush(stderr);
                        }
                    }
                    
                    // 停止检查定时器
                    fprintf(stderr, "[DAEMON] Slave checkTimer: Stopping check timer\n");
                    fflush(stderr);
                    checkTimer->stop();
                    checkTimer->deleteLater();
                    
                    // 启动master daemon的服务（带异常处理）
                    fprintf(stderr, "[DAEMON] Slave checkTimer: Calling promoteToMaster()...\n");
                    fflush(stderr);
                    try {
                        promoteToMaster();
                        fprintf(stderr, "[DAEMON] Slave checkTimer: promoteToMaster() completed\n");
                        fflush(stderr);
                    } catch (const std::exception& e) {
                        fprintf(stderr, "[DAEMON] Slave checkTimer: exception in promoteToMaster: %s\n", e.what());
                        fflush(stderr);
                        if (m_logger) {
                            m_logger->error(QString("Exception in promoteToMaster: %1").arg(e.what()));
                        }
                        // 即使promoteToMaster失败，也继续运行，不要崩溃
                    } catch (...) {
                        fprintf(stderr, "[DAEMON] Slave checkTimer: unknown exception in promoteToMaster\n");
                        fflush(stderr);
                        if (m_logger) {
                            m_logger->error("Unknown exception in promoteToMaster");
                        }
                        // 即使promoteToMaster失败，也继续运行，不要崩溃
                    }
                } else {
                    // 锁未获取，这是正常的（master还在运行）
                    // 不输出日志，避免日志过多
                }
            } catch (const std::exception& e) {
                fprintf(stderr, "[DAEMON] Slave checkTimer: exception in timer callback: %s\n", e.what());
                fflush(stderr);
                if (m_logger) {
                    try {
                        m_logger->error(QString("Exception in slave checkTimer: %1").arg(e.what()));
                    } catch (...) {
                        // 忽略日志记录异常
                    }
                }
                // 继续运行，不要因为异常而崩溃
            } catch (...) {
                fprintf(stderr, "[DAEMON] Slave checkTimer: unknown exception in timer callback\n");
                fflush(stderr);
                if (m_logger) {
                    try {
                        m_logger->error("Unknown exception in slave checkTimer");
                    } catch (...) {
                        // 忽略日志记录异常
                    }
                }
                // 继续运行，不要因为异常而崩溃
            }
        });
        checkTimer->start(2000); // 每2秒检查一次

        fprintf(stderr, "[DAEMON] initialize: Slave daemon check timer started\n");
        fflush(stderr);
        m_logger->info("Slave daemon initialized, waiting for promotion");
    }

    return true;
}

bool Supervisor::isMasterDaemon() const
{
    return m_context ? m_context->isMasterDaemon() : false;
}

void Supervisor::initializeComponents()
{
    // 创建注册表
    m_registry = new ProcessRegistry(this);
    m_context->setRegistry(m_registry);

    // 创建心跳策略和追踪器
    m_heartbeatPolicy = new HeartbeatPolicy(m_context->config().heartbeat());
    m_heartbeatTracker = new HeartbeatTracker(*m_heartbeatPolicy, this);
    m_context->setHeartbeatTracker(m_heartbeatTracker);

    // master daemon 且 showUi 时创建连接状态模型
    if (m_context->isMasterDaemon() && m_showUi) {
        /* 无 QObject 父对象，避免在 showConnectionStatusWindow 挂到引擎前触发 QML 侧 moveToThread 警告 */
        m_connectionStatusModel = new ConnectionStatusModel(nullptr);
    }
    // 创建IPC服务器（先创建，因为心跳服务器需要共享它）
    m_ipcServer = new DaemonIpcServer(m_registry, this);
    m_ipcServer->setIpcServerName(m_context->config().identity().ipcServerName);
    if (m_context->isMasterDaemon()) {
        m_ipcServer->setConnectionStatusModel(m_connectionStatusModel);
        if (!m_ipcServer->start()) {
            m_logger->error("Failed to start daemon IPC server");
            return;
        }
    }

    // 创建心跳服务器（使用共享的IPCServer）
    m_heartbeatServer = new HeartbeatServer(m_heartbeatTracker, this);
    if (m_context->isMasterDaemon()) {
        if (!m_heartbeatServer->start(m_ipcServer->ipcServer())) {
            m_logger->error("Failed to start heartbeat server");
            return;
        }
    }

    // 创建监控组件
    m_systemMonitor = new SystemMonitor(this);
    m_processMonitor = new ProcessMonitor(this);
    m_healthReport = new HealthReport(m_systemMonitor, m_processMonitor, this);
    m_context->setSystemMonitor(m_systemMonitor);

    if (m_context->isMasterDaemon()) {
        m_systemMonitor->start(m_context->config().monitor().checkIntervalMs);
    }

    // 创建状态机
    m_fsm = new SupervisorFSM(m_context, this);
}

void Supervisor::setupConnections()
{
    // FSM信号
    connect(m_fsm, &SupervisorFSM::stateChanged, this, &Supervisor::onStateChanged);
    connect(m_fsm, &SupervisorFSM::processStartRequested, this, &Supervisor::onProcessStartRequested);
    connect(m_fsm, &SupervisorFSM::processStopRequested, this, &Supervisor::onProcessStopRequested);
    connect(m_fsm, &SupervisorFSM::processRestartRequested, this, &Supervisor::onProcessRestartRequested);

    // 心跳信号
    connect(m_heartbeatServer, &HeartbeatServer::heartbeatReceived,
            this, &Supervisor::onHeartbeatReceived);
    connect(m_heartbeatServer, &HeartbeatServer::heartbeatTimeout,
            this, &Supervisor::onHeartbeatTimeout);

    // IPC信号
    connect(m_ipcServer, &DaemonIpcServer::processRegisterRequested,
            this, &Supervisor::onProcessRegisterRequested);
    connect(m_ipcServer, &DaemonIpcServer::processControlRequested,
            this, &Supervisor::onProcessControlRequested);
    connect(m_ipcServer, &DaemonIpcServer::processUiVisibilityRequested,
            this, &Supervisor::setProcessUiVisible);
    connect(m_ipcServer, &DaemonIpcServer::shutdownRequested,
            this, &Supervisor::shutdownAllProcesses);

    // 监控信号
    connect(m_processMonitor, &ProcessMonitor::processExited,
            this, &Supervisor::onProcessExited);
    connect(m_processMonitor, &ProcessMonitor::processStateChanged,
            this, &Supervisor::onProcessStateChanged);
    connect(m_systemMonitor, &SystemMonitor::resourceWarning,
            this, &Supervisor::onResourceWarning);

    // 注册信号
    connect(m_registry, &ProcessRegistry::processRegistered,
            this, &Supervisor::onProcessRegistered);
    connect(m_registry, &ProcessRegistry::processUnregistered,
            this, &Supervisor::onProcessUnregistered);
}

void Supervisor::startSlaveDaemon()
{
    QString appPath = QCoreApplication::applicationFilePath();
    QFileInfo appInfo(appPath);
    
    if (!appInfo.exists()) {
        m_logger->warning("Cannot find daemon executable: " + appPath);
        return;
    }
    
    QStringList args;
    if (m_showUi) args << "--showui";
    else args << "--noui";
    qint64 pid = 0;
    bool started = QProcess::startDetached(appPath, args, QString(), &pid);
    
    if (started) {
        m_logger->info(QString("Slave daemon process started with PID: %1").arg(pid));
    } else {
        m_logger->warning("Failed to start slave daemon process");
    }
}

void Supervisor::startBusinessProcesses()
{
    if (!m_context->isMasterDaemon()) {
        return;
    }

    QString daemonPath = QCoreApplication::applicationFilePath();
    QList<ProcessConfigDef> ordered = m_context->processConfigs();
    std::sort(ordered.begin(), ordered.end(), [](const ProcessConfigDef& a, const ProcessConfigDef& b) {
        if (a.startupOrder != b.startupOrder)
            return a.startupOrder < b.startupOrder;
        return a.name < b.name;
    });
    for (const auto& pc : ordered) {
        if (!pc.enabled)
            continue;
        if (isDaemonSelfMasterConfig(pc))
            continue;
        QTimer::singleShot(pc.startupDelayMs, this, [this, pc, daemonPath]() {
            if (isDaemonSelfSlaveConfig(pc)) {
                qint64 mp = 0, sp = 0;
                findDaemonProcesses(mp, sp);
                const qint64 self = QCoreApplication::applicationPid();
                if (sp > 0 && sp != self) {
                    if (m_logger)
                        m_logger->info(QStringLiteral("daemon slave already running (PID %1), skip start").arg(sp));
                    return;
                }
                startSlaveDaemon();
                return;
            }
            startProcess(pc.name, daemonPath);
        });
    }
}

bool Supervisor::isProcessRunning(qint64 pid) const
{
    if (pid <= 0) {
        return false;
    }
#ifdef Q_OS_WIN
    HANDLE hProcess = openProcessQueryLimited(static_cast<DWORD>(pid));
    if (hProcess == NULL) {
        if (GetLastError() == ERROR_ACCESS_DENIED)
            return true;
        return false;
    }
    DWORD exitCode;
    bool isRunning = false;
    if (GetExitCodeProcess(hProcess, &exitCode)) {
        isRunning = (exitCode == STILL_ACTIVE);
    }
    CloseHandle(hProcess);
    return isRunning;
#else
    // Linux/Mac: 使用 kill(pid, 0) 检查进程是否存在
    return (kill(static_cast<pid_t>(pid), 0) == 0);
#endif
}

bool Supervisor::isProcessRunningByName(const QString& executableName) const
{
    QString processName = executableName;
    // 确保进程名包含 .exe 扩展名（Windows）
#ifdef Q_OS_WIN
    if (!processName.endsWith(".exe", Qt::CaseInsensitive)) {
        processName += ".exe";
    }
    
    HANDLE hSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (hSnapshot == INVALID_HANDLE_VALUE) {
        fprintf(stderr, "[DAEMON] isProcessRunningByName: CreateToolhelp32Snapshot failed, error=%lu\n", GetLastError());
        fflush(stderr);
        return false;
    }
    
    PROCESSENTRY32W pe32;
    pe32.dwSize = sizeof(PROCESSENTRY32W);
    
    bool found = false;
    if (Process32FirstW(hSnapshot, &pe32)) {
        do {
            QString currentProcessName = QString::fromWCharArray(pe32.szExeFile);
            if (currentProcessName.compare(processName, Qt::CaseInsensitive) == 0) {
                // 检查进程是否真的在运行
                HANDLE hProcess = openProcessQueryLimited(pe32.th32ProcessID);
                if (hProcess != NULL) {
                    DWORD exitCode;
                    if (GetExitCodeProcess(hProcess, &exitCode)) {
                        if (exitCode == STILL_ACTIVE) {
                            found = true;
                        }
                    }
                    CloseHandle(hProcess);
                }
                if (found) {
                    break;
                }
            }
        } while (Process32NextW(hSnapshot, &pe32));
    }
    
    CloseHandle(hSnapshot);
    return found;
#else
    // Linux/Mac: 使用 pgrep 精确匹配进程名
    QProcess process;
    // 提取进程名（去掉路径和扩展名）
    QString baseName = QFileInfo(executableName).baseName();
    process.start("pgrep", QStringList() << "-x" << baseName);
    if (!process.waitForFinished(1000)) {
        return false;
    }
    return (process.exitCode() == 0 && !process.readAllStandardOutput().isEmpty());
#endif
}

qint64 Supervisor::findProcessPidByName(const QString& executableName) const
{
    QString processName = executableName;
    // 确保进程名包含 .exe 扩展名（Windows）
#ifdef Q_OS_WIN
    if (!processName.endsWith(".exe", Qt::CaseInsensitive)) {
        processName += ".exe";
    }
    
    HANDLE hSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (hSnapshot == INVALID_HANDLE_VALUE) {
        fprintf(stderr, "[DAEMON] findProcessPidByName: CreateToolhelp32Snapshot failed, error=%lu\n", GetLastError());
        fflush(stderr);
        return 0;
    }
    
    PROCESSENTRY32W pe32;
    pe32.dwSize = sizeof(PROCESSENTRY32W);
    
    qint64 foundPid = 0;
    if (Process32FirstW(hSnapshot, &pe32)) {
        do {
            QString currentProcessName = QString::fromWCharArray(pe32.szExeFile);
            if (currentProcessName.compare(processName, Qt::CaseInsensitive) == 0) {
                // 检查进程是否真的在运行
                HANDLE hProcess = openProcessQueryLimited(pe32.th32ProcessID);
                if (hProcess != NULL) {
                    DWORD exitCode;
                    if (GetExitCodeProcess(hProcess, &exitCode)) {
                        if (exitCode == STILL_ACTIVE) {
                            foundPid = static_cast<qint64>(pe32.th32ProcessID);
                            CloseHandle(hProcess);
                            break;
                        }
                    }
                    CloseHandle(hProcess);
                }
            }
        } while (Process32NextW(hSnapshot, &pe32));
    }
    
    CloseHandle(hSnapshot);
    return foundPid;
#else
    // Linux/Mac: 使用 pgrep 精确匹配进程名
    QProcess process;
    // 提取进程名（去掉路径和扩展名）
    QString baseName = QFileInfo(executableName).baseName();
    process.start("pgrep", QStringList() << "-x" << baseName);
    if (!process.waitForFinished(1000)) {
        return 0;
    }
    QByteArray output = process.readAllStandardOutput().trimmed();
    if (output.isEmpty()) {
        return 0;
    }
    // 返回第一个匹配的PID
    bool ok;
    qint64 pid = output.split('\n').first().trimmed().toLongLong(&ok);
    return ok ? pid : 0;
#endif
}

qint64 Supervisor::findChildProcessPid(const QString& childName) const
{
    qint64 pid = ChildProcessPidFile::readPid(childName);
    if (pid <= 0)
        return 0;
    if (!isProcessRunning(pid))
        return 0;

    const QString daemonExe = daemonExecutableCanonicalPath();

#ifdef Q_OS_WIN
    const QString procImg = imagePathForPidWin(pid);
    if (!procImg.isEmpty() && procImg.compare(daemonExe, Qt::CaseInsensitive) != 0) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld executable mismatch (stale pid file), clearing\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid));
        fflush(stderr);
        ChildProcessPidFile::removePid(childName);
        return 0;
    }
    const QString cmd = readWindowsProcessCommandLine(pid);
    if (!cmd.isEmpty() && !commandLineMatchesChild(cmd, childName)) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld is not --child=%s (stale pid file), clearing\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid), childName.toLocal8Bit().constData());
        fflush(stderr);
        ChildProcessPidFile::removePid(childName);
        return 0;
    }
    if (cmd.isEmpty() && procImg.isEmpty()) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld could not verify image/cmdline, trusting pid file\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid));
        fflush(stderr);
    } else if (cmd.isEmpty()) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld could not read cmdline, trusting pid file\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid));
        fflush(stderr);
    }
#else
    const QString procImg = imagePathForPidUnix(pid);
    if (!procImg.isEmpty() && procImg != daemonExe) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld executable mismatch (stale pid file), clearing\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid));
        fflush(stderr);
        ChildProcessPidFile::removePid(childName);
        return 0;
    }
    const QString cmd = readUnixProcessCommandLine(pid);
    if (!cmd.isEmpty() && !commandLineMatchesChild(cmd, childName)) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld is not --child=%s (stale pid file), clearing\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid), childName.toLocal8Bit().constData());
        fflush(stderr);
        ChildProcessPidFile::removePid(childName);
        return 0;
    }
    if (cmd.isEmpty() && procImg.isEmpty()) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld could not verify image/cmdline, trusting pid file\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid));
        fflush(stderr);
    } else if (cmd.isEmpty()) {
        fprintf(stderr, "[DAEMON] findChildProcessPid(%s): pid %lld could not read cmdline, trusting pid file\n",
                childName.toLocal8Bit().constData(), static_cast<long long>(pid));
        fflush(stderr);
    }
#endif
    return pid;
}

bool Supervisor::isChildProcessRunning(const QString& childName) const
{
    return findChildProcessPid(childName) > 0;
}

void Supervisor::discoverExistingProcesses()
{
    if (!m_context || !m_context->isMasterDaemon()) {
        fprintf(stderr, "[DAEMON] discoverExistingProcesses: Not master daemon, skipping\n");
        fflush(stderr);
        return;
    }
    
    fprintf(stderr, "[DAEMON] discoverExistingProcesses: Starting discovery...\n");
    fflush(stderr);
    
    QString daemonPath = QCoreApplication::applicationFilePath();
    // 遍历所有配置的进程（子进程均为 daemon.exe --child=name）
    for (const auto& config : m_context->processConfigs()) {
        if (isDaemonSelfProcessName(config.name)) continue;

        QString processName = config.name;
        
        // 检查进程是否已经在注册表中
        if (m_registry && m_registry->isRegistered(processName)) {
            fprintf(stderr, "[DAEMON] discoverExistingProcesses: Process %s already registered, skipping\n", 
                    processName.toLocal8Bit().constData());
            fflush(stderr);
            continue;
        }
        
        // 通过 PID 文件查找子进程 PID
        qint64 pid = findChildProcessPid(processName);
        
        if (pid > 0) {
            fprintf(stderr, "[DAEMON] discoverExistingProcesses: Found process %s with PID %lld\n", 
                    processName.toLocal8Bit().constData(), pid);
            fflush(stderr);
            
            // 注册到 ProcessRegistry
            if (m_registry) {
                if (!isDaemonSelfProcessName(processName)) {
                    QString execPath = daemonPath + " --child=" + processName;
                    bool registered = m_registry->registerProcess(processName, pid, execPath);
                    if (registered) {
                        fprintf(stderr, "[DAEMON] discoverExistingProcesses: Registered %s (PID: %lld) to ProcessRegistry\n", 
                                processName.toLocal8Bit().constData(), pid);
                        fflush(stderr);
                        
                        // 注册到 ProcessMonitor
                        if (m_processMonitor) {
                            m_processMonitor->registerProcessByPid(processName, pid);
                            fprintf(stderr, "[DAEMON] discoverExistingProcesses: Registered %s (PID: %lld) to ProcessMonitor\n", 
                                    processName.toLocal8Bit().constData(), pid);
                            fflush(stderr);
                        }
                        
                        // 更新连接状态模型（如果存在）
                        if (m_connectionStatusModel) {
                            m_connectionStatusModel->updateStatus(processName, "Connected");
                            fprintf(stderr, "[DAEMON] discoverExistingProcesses: Updated connection status for %s\n", 
                                    processName.toLocal8Bit().constData());
                            fflush(stderr);
                        }
                    } else {
                        fprintf(stderr, "[DAEMON] discoverExistingProcesses: Failed to register %s (may already be registered)\n", 
                                processName.toLocal8Bit().constData());
                        fflush(stderr);
                    }
                }
            }
        } else {
            fprintf(stderr, "[DAEMON] discoverExistingProcesses: Process %s not found\n", 
                    processName.toLocal8Bit().constData());
            fflush(stderr);
        }
    }
    
    fprintf(stderr, "[DAEMON] discoverExistingProcesses: Discovery completed\n");
    fflush(stderr);
}

void Supervisor::startProcess(const QString& processName, const QString& executablePath)
{
    try {
        if (!m_context || !m_context->isMasterDaemon()) {
            fprintf(stderr, "[DAEMON] startProcess(%s) not master daemon or context null, returning\n", processName.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }
        if (m_shuttingDown || (m_context && m_context->isShuttingDown())) {
            fprintf(stderr, "[DAEMON] startProcess(%s) skipped: shutting down\n", processName.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }

        // 子进程（daemon.exe --child=name）：通过 PID 文件检查是否已运行
        const bool isChild = !isDaemonSelfProcessName(processName);
        if (isChild && isChildProcessRunning(processName)) {
            if (m_logger) {
                m_logger->info(QString("Child process %1 is already running, skipping duplicate start").arg(processName));
            }
            fprintf(stderr, "[DAEMON] startProcess(%s): child already running, skipping\n", processName.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }
        
        // 若该进程已注册但进程不在运行（可能是daemon重启），清理注册信息
        if (m_registry && m_registry->isRegistered(processName)) {
            ProcessRegistry::ProcessEntry entry = m_registry->getProcess(processName);
            if (m_logger) {
                m_logger->warning(QString("Process %1 registered but not running (PID: %2), cleaning up registry")
                                 .arg(processName).arg(entry.osPid));
            }
            m_registry->unregisterProcess(processName);
            if (m_processMonitor) {
                m_processMonitor->unregisterProcess(processName);
            }
        }

        QFileInfo fileInfo(executablePath);
        if (!fileInfo.exists()) {
            if (m_logger) {
                m_logger->warning("Daemon executable not found: " + executablePath);
            }
            fprintf(stderr, "[DAEMON] startProcess(%s) daemon not found: %s\n", 
                    processName.toLocal8Bit().constData(), executablePath.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }

        QStringList args;
        if (isChild) {
            args << "--child" << processName;
            // Qt Creator 调主进程时带 -qmljsdebugger=...；main 已写入环境变量，真正运行 qtbase|Main 的是 primary-host
            if (processName == QStringLiteral("primary-host")) {
                const QByteArray fwd = qgetenv("HOST_DAEMON_FORWARD_QMLJSDEBUGGER");
                if (!fwd.isEmpty()) {
                    args << QString::fromUtf8(fwd);
                    fprintf(stderr, "[DAEMON] startProcess(%s): appending forwarded QML debugger argv token\n",
                            processName.toLocal8Bit().constData());
                    fflush(stderr);
                }
            }
        }
        qint64 pid = 0;
        QString workingDir = QFileInfo(executablePath).absolutePath();
        bool started = QProcess::startDetached(executablePath, args, workingDir, &pid);
        
        if (!started || pid <= 0) {
            if (m_logger) {
                m_logger->error("Failed to start detached process: " + processName);
            }
            fprintf(stderr, "[DAEMON] startProcess(%s) failed to start detached process\n", 
                    processName.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }
        
        fprintf(stderr, "[DAEMON] startProcess(%s) started detached process with PID: %lld\n", 
                processName.toLocal8Bit().constData(), pid);
        fflush(stderr);
        
        // 注册进程（通过PID，因为进程是独立启动的）
        {
            fprintf(stderr, "[DAEMON] startProcess(%s) before registerProcess/registerProcessByPid\n", processName.toLocal8Bit().constData());
            fflush(stderr);
            
            if (!m_registry) {
                fprintf(stderr, "[DAEMON] startProcess(%s) m_registry is null!\n", processName.toLocal8Bit().constData());
                fflush(stderr);
                return;
            }
            
            m_registry->registerProcess(processName, pid, executablePath + (isChild ? " --child=" + processName : ""));
            fprintf(stderr, "[DAEMON] startProcess(%s) after registerProcess, before ProcessMonitor::registerProcessByPid\n", processName.toLocal8Bit().constData());
            fflush(stderr);
            
            if (!m_processMonitor) {
                fprintf(stderr, "[DAEMON] startProcess(%s) m_processMonitor is null!\n", processName.toLocal8Bit().constData());
                fflush(stderr);
                return;
            }
            
            m_processMonitor->registerProcessByPid(processName, pid);
            fprintf(stderr, "[DAEMON] startProcess(%s) after ProcessMonitor::registerProcessByPid\n", processName.toLocal8Bit().constData());
            fflush(stderr);

            // 子进程启动后立即更新 UI 连接状态和 PID（fallback，IPC register 可能稍后到达）
            if (isChild && m_connectionStatusModel) {
                QString timestamp = QDateTime::currentDateTime().toString("hh:mm:ss");
                m_connectionStatusModel->updateStatus(processName, "Connected", timestamp);
                m_connectionStatusModel->updatePerformance(processName, pid, 0.0, 0.0);
                // 创建性能监控器，用于采集子进程 CPU/内存（子进程心跳不包含这些数据）
                if (!m_performanceMonitors.contains(processName)) {
                    ProcessPerformanceMonitor* monitor = new ProcessPerformanceMonitor(this);
                    monitor->startMonitoring(pid, 2000);
                    m_performanceMonitors[processName] = monitor;
                    m_childPids[processName] = pid;
                }
            }

            if (m_logger) {
                m_logger->info(QString("Started detached process: %1 PID: %2").arg(processName).arg(pid));
            }
            if (m_auditLog) {
                m_auditLog->logProcessStart(processName, pid);
            }
        }
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] startProcess(%s) exception: %s\n", processName.toLocal8Bit().constData(), e.what());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Exception in startProcess for %1: %2").arg(processName).arg(e.what()));
        }
        // 注意：这里不能 delete process，因为可能已经被注册到 ProcessMonitor
    } catch (...) {
        fprintf(stderr, "[DAEMON] startProcess(%s) unknown exception\n", processName.toLocal8Bit().constData());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Unknown exception in startProcess for %1").arg(processName));
        }
        // 注意：这里不能 delete process，因为可能已经被注册到 ProcessMonitor
    }
}

void Supervisor::stopProcess(const QString& processName)
{
    try {
        fprintf(stderr, "[DAEMON] Supervisor::stopProcess entry name=%s\n", processName.toLocal8Bit().constData());
        fflush(stderr);
        
        if (!m_registry) {
            fprintf(stderr, "[DAEMON] Supervisor::stopProcess m_registry is null!\n");
            fflush(stderr);
            return;
        }
        
        ProcessRegistry::ProcessEntry entry = m_registry->getProcess(processName);
        if (entry.process) {
            // 通过QProcess管理的进程（旧方式，保留兼容性）
            // 先取消注册，避免触发退出处理
            if (m_processMonitor) {
                m_processMonitor->unregisterProcess(processName);
            }
            
            if (entry.process->state() != QProcess::NotRunning) {
                entry.process->terminate();
                if (!entry.process->waitForFinished(3000)) {
                    entry.process->kill();
                    entry.process->waitForFinished(1000);
                }
            }
            
            // 清理进程对象
            entry.process->deleteLater();
        } else if (entry.osPid > 0) {
            // 独立启动的进程（通过PID管理），使用操作系统API终止
            if (m_processMonitor) {
                m_processMonitor->unregisterProcess(processName);
            }
            
            // 使用操作系统API终止进程
#ifdef Q_OS_WIN
            HANDLE hProcess = openProcessTerminate(static_cast<DWORD>(entry.osPid));
            if (hProcess) {
                TerminateProcess(hProcess, 1);
                CloseHandle(hProcess);
                fprintf(stderr, "[DAEMON] Supervisor::stopProcess terminated process %s (PID: %lld) via TerminateProcess\n", 
                        processName.toLocal8Bit().constData(), entry.osPid);
                fflush(stderr);
            } else {
                const DWORD err = GetLastError();
                /* ERROR_INVALID_PARAMETER：PID 已无效（子进程通常已退出），重启路径下属预期，不必当失败 */
                if (err == ERROR_INVALID_PARAMETER) {
                    fprintf(stderr, "[DAEMON] Supervisor::stopProcess: %s PID %lld already gone (err=87), nothing to terminate\n",
                            processName.toLocal8Bit().constData(), entry.osPid);
                } else {
                    fprintf(stderr, "[DAEMON] Supervisor::stopProcess failed to open process %s (PID: %lld) for termination (err=%lu)\n", 
                            processName.toLocal8Bit().constData(), entry.osPid,
                            static_cast<unsigned long>(err));
                }
                fflush(stderr);
            }
#else
            // Linux/Mac: 使用kill发送SIGTERM，然后SIGKILL
            if (kill(static_cast<pid_t>(entry.osPid), SIGTERM) == 0) {
                // 等待进程退出
                QThread::msleep(1000);
                // 如果进程还在运行，发送SIGKILL强制终止
                if (kill(static_cast<pid_t>(entry.osPid), 0) == 0) {
                    kill(static_cast<pid_t>(entry.osPid), SIGKILL);
                }
                fprintf(stderr, "[DAEMON] Supervisor::stopProcess terminated process %s (PID: %lld) via kill\n", 
                        processName.toLocal8Bit().constData(), entry.osPid);
                fflush(stderr);
            } else {
                fprintf(stderr, "[DAEMON] Supervisor::stopProcess failed to terminate process %s (PID: %lld)\n", 
                        processName.toLocal8Bit().constData(), entry.osPid);
                fflush(stderr);
            }
#endif
        } else {
            // 即使进程对象不存在，也尝试取消注册（可能已经被清理）
            if (m_processMonitor) {
                m_processMonitor->unregisterProcess(processName);
            }
        }
        m_registry->unregisterProcess(processName);
        
        if (m_logger) {
            m_logger->info("Stopped process: " + processName);
        }
        if (m_auditLog) {
            m_auditLog->logProcessStop(processName, 0);
        }
        
        fprintf(stderr, "[DAEMON] Supervisor::stopProcess done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] Supervisor::stopProcess exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Exception in stopProcess: %1").arg(e.what()));
        }
    } catch (...) {
        fprintf(stderr, "[DAEMON] Supervisor::stopProcess unknown exception\n");
        fflush(stderr);
        if (m_logger) {
            m_logger->error("Unknown exception in stopProcess");
        }
    }
}

void Supervisor::restartProcess(const QString& processName)
{
    try {
        fprintf(stderr, "[DAEMON] Supervisor::restartProcess entry name=%s\n", processName.toLocal8Bit().constData());
        fflush(stderr);
        
        if (!m_logger) {
            fprintf(stderr, "[DAEMON] Supervisor::restartProcess m_logger is null!\n");
            fflush(stderr);
            return;
        }
        
        m_logger->warning("Restarting process: " + processName);
        
        if (m_auditLog && m_registry) {
            ProcessRegistry::ProcessEntry entry = m_registry->getProcess(processName);
            m_auditLog->logProcessRestart(processName, entry.name.isEmpty() ? 0 : entry.restartCount + 1);
        }
        
        stopProcess(processName);
        
        // 找到对应的配置
        QString daemonPath = QCoreApplication::applicationFilePath();
        for (const auto& config : m_context->processConfigs()) {
            if (config.name == processName) {
                QTimer::singleShot(1000, this, [this, processName, daemonPath]() {
                    if (m_shuttingDown || (m_context && m_context->isShuttingDown())) {
                        fprintf(stderr, "[DAEMON] Supervisor::restartProcess timer: skip start %s (shutting down)\n",
                                processName.toLocal8Bit().constData());
                        fflush(stderr);
                        return;
                    }
                    startProcess(processName, daemonPath);
                });
                fprintf(stderr, "[DAEMON] Supervisor::restartProcess scheduled restart for %s\n", processName.toLocal8Bit().constData());
                fflush(stderr);
                return;
            }
        }
        
        fprintf(stderr, "[DAEMON] Supervisor::restartProcess no config found for %s\n", processName.toLocal8Bit().constData());
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] Supervisor::restartProcess exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Exception in restartProcess: %1").arg(e.what()));
        }
    } catch (...) {
        fprintf(stderr, "[DAEMON] Supervisor::restartProcess unknown exception\n");
        fflush(stderr);
        if (m_logger) {
            m_logger->error("Unknown exception in restartProcess");
        }
    }
}

void Supervisor::refreshHeartbeatMonitoredNames()
{
    if (!m_heartbeatServer || !m_context)
        return;
    QStringList names;
    for (const auto& pc : m_context->processConfigs()) {
        if (!pc.enabled)
            continue;
        if (isDaemonSelfProcessName(pc.name))
            continue;
        names.append(pc.name);
    }
    m_heartbeatServer->setMonitoredProcessNames(names);
}

QString Supervisor::resolveConfiguredProcessName(const QString& reportedName) const
{
    if (!m_context || reportedName.isEmpty())
        return QString();
    for (const auto& c : m_context->processConfigs()) {
        if (c.name == reportedName)
            return c.name;
        for (const QString& a : c.ipcAliases) {
            if (a == reportedName)
                return c.name;
        }
    }
    return QString();
}

bool Supervisor::isConfiguredBusinessChild(const QString& processName) const
{
    if (!m_context || processName.isEmpty())
        return false;
    for (const auto& c : m_context->processConfigs()) {
        if (c.name == processName && !isDaemonSelfProcessName(c.name))
            return true;
    }
    return false;
}

void Supervisor::onStateChanged(const QString& stateName)
{
    m_logger->info("FSM state changed to: " + stateName);
    if (m_context && stateName == QLatin1String("ActiveState")) {
        refreshHeartbeatMonitoredNames();
    }
    if (m_connectionStatusModel && stateName == "ActiveState" && m_context) {
        m_connectionStatusModel->setProcessConfigs(m_context->processConfigs());
    }
}

void Supervisor::onProcessStartRequested(const QString& processName)
{
    m_logger->info(QString("[DAEMON] onProcessStartRequested: %1").arg(processName));
    QString daemonPath = QCoreApplication::applicationFilePath();
    for (const auto& config : m_context->processConfigs()) {
        if (config.name != processName || !config.enabled)
            continue;
        if (isDaemonSelfSlaveConfig(config)) {
            qint64 mp = 0, sp = 0;
            findDaemonProcesses(mp, sp);
            const qint64 self = QCoreApplication::applicationPid();
            if (sp > 0 && sp != self) {
                if (m_logger) {
                    m_logger->info(QStringLiteral("onProcessStartRequested: daemon slave already running (PID %1), skip")
                                       .arg(sp));
                }
                return;
            }
            startSlaveDaemon();
            return;
        }
        startProcess(processName, daemonPath);
        return;
    }
}

void Supervisor::onProcessStopRequested(const QString& processName)
{
    stopProcess(processName);
}

void Supervisor::onProcessRestartRequested(const QString& processName)
{
    try {
        fprintf(stderr, "[DAEMON] Supervisor::onProcessRestartRequested entry name=%s\n", processName.toLocal8Bit().constData());
        fflush(stderr);
        restartProcess(processName);
        fprintf(stderr, "[DAEMON] Supervisor::onProcessRestartRequested done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] Supervisor::onProcessRestartRequested exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Exception in onProcessRestartRequested: %1").arg(e.what()));
        }
    } catch (...) {
        fprintf(stderr, "[DAEMON] Supervisor::onProcessRestartRequested unknown exception\n");
        fflush(stderr);
        if (m_logger) {
            m_logger->error("Unknown exception in onProcessRestartRequested");
        }
    }
}

void Supervisor::onHeartbeatReceived(const QString& /*emitterName*/, const HeartbeatPacket& packet)
{
    try {
        const QString processName = packet.processName;
        if (m_connectionStatusModel && !processName.isEmpty()) {
            QString timestamp = QDateTime::fromMSecsSinceEpoch(packet.timestampMs).toString("hh:mm:ss");
            m_connectionStatusModel->updateStatus(processName, "Connected", timestamp);

            double cpuUsage = packet.cpuUsage;
            double memoryUsageMB = packet.memoryUsageMB;
            if (packet.pid > 0 && cpuUsage == 0.0 && memoryUsageMB == 0.0) {
                ProcessPerformanceMonitor* monitor = nullptr;
                qint64 oldPid = m_childPids.value(processName, 0);
                if (!m_performanceMonitors.contains(processName)) {
                    monitor = new ProcessPerformanceMonitor(this);
                    monitor->startMonitoring(packet.pid, 2000);
                    m_performanceMonitors[processName] = monitor;
                    m_childPids[processName] = packet.pid;
                } else {
                    monitor = m_performanceMonitors[processName];
                    if (monitor && oldPid != packet.pid) {
                        monitor->stopMonitoring();
                        monitor->startMonitoring(packet.pid, 2000);
                        m_childPids[processName] = packet.pid;
                    }
                }
                if (monitor) {
                    cpuUsage = monitor->getCpuUsage(packet.pid);
                    memoryUsageMB = monitor->getMemoryUsageMB(packet.pid);
                }
            }

            m_connectionStatusModel->updatePerformance(processName, packet.pid, cpuUsage, memoryUsageMB);

            if (!m_heartbeatFirstLoggedNames.contains(processName)) {
                m_heartbeatFirstLoggedNames.insert(processName);
                if (m_logger) {
                    m_logger->info(QStringLiteral("First heartbeat from %1 (PID=%2)")
                                       .arg(processName)
                                       .arg(packet.pid));
                }
            }
        }

        if (!m_fsm) {
            if (m_logger)
                m_logger->error(QStringLiteral("onHeartbeatReceived: FSM is null"));
            return;
        }
        const QString nameForFsm = packet.processName.isEmpty() ? QString() : packet.processName;
        HeartbeatReceivedEvent* event = new HeartbeatReceivedEvent(nameForFsm, QDateTime::currentDateTime());
        m_fsm->postEvent(event);
    } catch (const std::exception& e) {
        if (m_logger)
            m_logger->error(QStringLiteral("onHeartbeatReceived exception: %1").arg(e.what()));
    } catch (...) {
        if (m_logger)
            m_logger->error(QStringLiteral("onHeartbeatReceived: unknown exception"));
    }
}

void Supervisor::onHeartbeatTimeout(const QString& processName)
{
    if (m_shuttingDown || (m_context && m_context->isShuttingDown())) {
        fprintf(stderr, "[DAEMON] Supervisor::onHeartbeatTimeout: Shutting down, ignoring timeout for %s\n",
                processName.toLocal8Bit().constData());
        fflush(stderr);
        return;
    }

    m_logger->warning(QString("Heartbeat timeout for process: %1").arg(processName));

    HeartbeatTimeoutEvent* event = new HeartbeatTimeoutEvent(
        processName,
        m_heartbeatTracker->lastHeartbeatTime(processName),
        m_heartbeatTracker->getMissedCount(processName)
    );
    m_fsm->postEvent(event);
}

void Supervisor::onProcessRegisterRequested(const QString& processName, qint64 osPid)
{
    const QString normalizedName = resolveConfiguredProcessName(processName);

    if (!normalizedName.isEmpty()) {
        m_registry->registerProcess(normalizedName, osPid);
        Logger_InfoM("system", "Supervisor", "Registered process with normalized name: %s from original: %s",
            qPrintable(normalizedName), qPrintable(processName));
    } else {
        Logger_WarnM("system", "Supervisor", "Failed to register process: no processes.json entry for reported name: %s",
            qPrintable(processName));
    }
}

void Supervisor::onProcessControlRequested(const QString& processName, ProcessControlCommand command)
{
    switch (command) {
    case ProcessControlCommand::Start:
        onProcessStartRequested(processName);
        break;
    case ProcessControlCommand::Stop:
        onProcessStopRequested(processName);
        break;
    case ProcessControlCommand::Restart:
        onProcessRestartRequested(processName);
        break;
    default:
        break;
    }
}

void Supervisor::onProcessExited(const QString& processName, int exitCode, QProcess::ExitStatus exitStatus)
{
    Logger_InfoM("system", "Supervisor", "[DAEMON] Supervisor::onProcessExited entry name=%s exitCode=%d",
        qPrintable(processName), exitCode);
    fflush(stdout); fflush(stderr);
    try {
        // 验证进程名有效性
        if (processName.isEmpty()) {
            fprintf(stderr, "[DAEMON] Supervisor::onProcessExited processName is empty!\n");
            fflush(stderr);
            return;
        }
        
        if (!m_logger) {
            fprintf(stderr, "[DAEMON] Supervisor::onProcessExited m_logger is null!\n");
            fflush(stderr);
            return;
        }
        try {
            m_logger->warning(QString("Process exited: %1 Exit code: %2 Status: %3")
                              .arg(processName).arg(exitCode).arg(exitStatus == QProcess::CrashExit ? "Crash" : "Normal"));
        } catch (...) {
            fprintf(stderr, "[DAEMON] Supervisor::onProcessExited exception in logger->warning\n");
            fflush(stderr);
        }
        
        // 使用 QTimer 延迟处理，避免在信号处理中直接访问可能无效的对象
        QTimer::singleShot(0, this, [this, processName, exitCode, exitStatus]() {
            try {
                this->handleProcessExited(processName, exitCode, exitStatus);
            } catch (const std::exception& e) {
                fprintf(stderr, "[DAEMON] Supervisor::onProcessExited timer callback exception: %s\n", e.what());
                fflush(stderr);
            } catch (...) {
                fprintf(stderr, "[DAEMON] Supervisor::onProcessExited timer callback unknown exception\n");
                fflush(stderr);
            }
        });
        
        fprintf(stderr, "[DAEMON] Supervisor::onProcessExited scheduled timer, returning\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] Supervisor::onProcessExited exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            try {
                m_logger->error(QString("Exception in onProcessExited: %1").arg(e.what()));
            } catch (...) {
                // 忽略日志记录异常
            }
        }
    } catch (...) {
        fprintf(stderr, "[DAEMON] Supervisor::onProcessExited unknown exception\n");
        fflush(stderr);
        if (m_logger) {
            try {
                m_logger->error("Unknown exception in onProcessExited");
            } catch (...) {
                // 忽略日志记录异常
            }
        }
    }
}

void Supervisor::handleProcessExited(const QString& processName, int exitCode, QProcess::ExitStatus exitStatus)
{
    try {
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited entry name=%s exitCode=%d\n", 
                processName.toLocal8Bit().constData(), exitCode);
        fflush(stderr);
        
        // 验证进程名有效性
        if (processName.isEmpty()) {
            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited processName is empty!\n");
            fflush(stderr);
            return;
        }
        
        // 记录审计日志
        try {
            if (m_auditLog) {
                if (exitStatus == QProcess::CrashExit || exitCode != 0) {
                    m_auditLog->logProcessCrash(processName, QString("Exit code: %1").arg(exitCode));
                } else {
                    m_auditLog->logProcessStop(processName, exitCode);
                }
            }
        } catch (...) {
            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited exception in auditLog\n");
            fflush(stderr);
        }
        
        // 如果正在关闭所有进程，不触发恢复流程
        if (m_shuttingDown) {
            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited shutting down, skipping recovery for %s\n", 
                    processName.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }
        
        // 无论exitCode是什么，进程退出都应该立即触发恢复流程
        // 这样可以避免等待心跳超时（10秒）才能检测到进程退出
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited process exited (exitCode=%d, exitStatus=%d), triggering recovery\n", 
                exitCode, static_cast<int>(exitStatus));
        fflush(stderr);
        
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited before checking m_fsm\n");
        fflush(stderr);
        
        // 发送进程退出事件到FSM（只在ActiveState时处理）
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited before checking if m_fsm exists\n");
        fflush(stderr);
        if (m_fsm) {
                fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited m_fsm exists, entering try block\n");
                fflush(stderr);
                try {
                    QString currentState;
                    try {
                        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited calling currentStateName\n");
                        fflush(stderr);
                        currentState = m_fsm->currentStateName();
                        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited currentState=%s\n", currentState.toLocal8Bit().constData());
                        fflush(stderr);
                    } catch (const std::exception& e) {
                        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited exception calling currentStateName: %s\n", e.what());
                        fflush(stderr);
                        currentState = QString();
                    } catch (...) {
                        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited unknown exception calling currentStateName\n");
                        fflush(stderr);
                        currentState = QString();
                    }
                    
                    Logger_InfoM("system", "Supervisor", "[DAEMON] Supervisor::handleProcessExited FSM state=%s",
                        qPrintable(currentState));
                    fflush(stdout); fflush(stderr);
                    
                    if (currentState == "ActiveState") {
                        Logger_InfoM("system", "Supervisor",
                            "[DAEMON] Supervisor::handleProcessExited about to postEvent ProcessExitedEvent %s",
                            qPrintable(processName));
                        fflush(stdout); fflush(stderr);
                        ProcessExitedEvent* event = nullptr;
                        try {
                            event = new ProcessExitedEvent(processName, exitCode, exitStatus);
                            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited before m_fsm->postEvent\n");
                            fflush(stderr);
                            if (m_fsm) {
                                m_fsm->postEvent(event);
                                fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited after m_fsm->postEvent\n");
                                fflush(stderr);
                            } else {
                                fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited m_fsm became null before postEvent\n");
                                fflush(stderr);
                                delete event;
                            }
                        } catch (const std::exception& e) {
                            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited exception in postEvent: %s\n", e.what());
                            fflush(stderr);
                            if (event) {
                                delete event;
                            }
                        } catch (...) {
                            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited unknown exception in postEvent\n");
                            fflush(stderr);
                            if (event) {
                                delete event;
                            }
                        }
                        Logger_InfoM("system", "Supervisor",
                            "[DAEMON] Supervisor::handleProcessExited postEvent done %s", qPrintable(processName));
                        fflush(stdout); fflush(stderr);
                    } else {
                        // 如果不在ActiveState，检查是否正在关闭
                        if (m_shuttingDown || (m_context && m_context->isShuttingDown())) {
                            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited shutting down, skipping restart for %s\n", 
                                    processName.toLocal8Bit().constData());
                            fflush(stderr);
                            return;
                        }
                        
                        // 如果不在ActiveState，直接重启
                        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited not in ActiveState, scheduling restart\n");
                        fflush(stderr);
                        bool autoRestart = false;
                        try {
                            if (m_context) {
                                autoRestart = m_context->config().processStart().autoRestart;
                            }
                        } catch (...) {
                            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited exception getting autoRestart config\n");
                            fflush(stderr);
                            autoRestart = true; // 默认重启
                        }
                        if (autoRestart) {
                            QTimer::singleShot(1000, this, [this, processName]() {
                                try {
                                    fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited timer callback, calling onProcessRestartRequested for %s\n", 
                                            processName.toLocal8Bit().constData());
                                    fflush(stderr);
                                    onProcessRestartRequested(processName);
                                } catch (...) {
                                    fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited timer callback exception\n");
                                    fflush(stderr);
                                }
                            });
                        }
                    }
                } catch (const std::exception& e) {
                    fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited exception in FSM handling: %s\n", e.what());
                    fflush(stderr);
                    // 如果FSM处理失败，直接重启
                    bool autoRestart = false;
                    try {
                        if (m_context) {
                            autoRestart = m_context->config().processStart().autoRestart;
                        }
                    } catch (...) {
                        autoRestart = true; // 默认重启
                    }
                    if (autoRestart) {
                        QTimer::singleShot(1000, this, [this, processName]() {
                            try {
                                onProcessRestartRequested(processName);
                            } catch (...) {
                                fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited restart timer exception\n");
                                fflush(stderr);
                            }
                        });
                    }
                } catch (...) {
                    fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited unknown exception in FSM handling\n");
                    fflush(stderr);
                    // 如果FSM处理失败，直接重启
                    bool autoRestart = false;
                    try {
                        if (m_context) {
                            autoRestart = m_context->config().processStart().autoRestart;
                        }
                    } catch (...) {
                        autoRestart = true; // 默认重启
                    }
                    if (autoRestart) {
                        QTimer::singleShot(1000, this, [this, processName]() {
                            try {
                                onProcessRestartRequested(processName);
                            } catch (...) {
                                fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited restart timer exception\n");
                                fflush(stderr);
                            }
                        });
                    }
                }
            } else {
                // 如果FSM不可用，直接重启
                fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited m_fsm is null, scheduling restart\n");
                fflush(stderr);
                bool autoRestart = false;
                try {
                    if (m_context) {
                        autoRestart = m_context->config().processStart().autoRestart;
                    }
                } catch (...) {
                    autoRestart = true; // 默认重启
                }
                if (autoRestart) {
                    QTimer::singleShot(1000, this, [this, processName]() {
                        try {
                            onProcessRestartRequested(processName);
                        } catch (...) {
                            fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited restart timer exception\n");
                            fflush(stderr);
                        }
                    });
                }
            }
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            try {
                m_logger->error(QString("Exception in handleProcessExited: %1").arg(e.what()));
            } catch (...) {
                // 忽略日志记录异常
            }
        }
    } catch (...) {
        fprintf(stderr, "[DAEMON] Supervisor::handleProcessExited unknown exception\n");
        fflush(stderr);
        if (m_logger) {
            try {
                m_logger->error("Unknown exception in handleProcessExited");
            } catch (...) {
                // 忽略日志记录异常
            }
        }
    }
}

void Supervisor::onProcessStateChanged(const QString& processName, QProcess::ProcessState state)
{
    m_logger->debug(QString("Process state changed: %1 -> %2").arg(processName).arg(static_cast<int>(state)));
}

void Supervisor::onResourceWarning(const QString& resource, double value)
{
    m_logger->warning(QString("Resource warning: %1 = %2").arg(resource).arg(value));
}

void Supervisor::onProcessRegistered(const QString& processName)
{
    m_logger->info("Process registered: " + processName);
}

void Supervisor::onProcessUnregistered(const QString& processName)
{
    m_logger->info("Process unregistered: " + processName);
    m_heartbeatFirstLoggedNames.remove(processName);
}

void Supervisor::promoteToMaster()
{
    try {
        if (!m_context || !m_context->isMasterDaemon()) {
            fprintf(stderr, "[DAEMON] promoteToMaster: not master daemon or context null\n");
            fflush(stderr);
            return;
        }
        
        if (!m_logger) {
            fprintf(stderr, "[DAEMON] promoteToMaster: m_logger is null!\n");
            fflush(stderr);
            return;
        }
        
        m_logger->info("Promoting slave daemon to master - starting services");
        
        // 创建连接状态模型（若 showUi 且还没有）
        try {
            if (m_showUi && !m_connectionStatusModel) {
                m_connectionStatusModel = new ConnectionStatusModel(nullptr);
                m_logger->info("ConnectionStatusModel created after promotion");
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception creating ConnectionStatusModel: %s\n", e.what());
            fflush(stderr);
            m_logger->error(QString("Exception creating ConnectionStatusModel: %1").arg(e.what()));
            // 继续执行，即使模型创建失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception creating ConnectionStatusModel\n");
            fflush(stderr);
            m_logger->error("Unknown exception creating ConnectionStatusModel");
            // 继续执行，即使模型创建失败
        }
        
        // 发现并注册现有进程（在slave提升为master时，需要发现已运行的进程）
        try {
            fprintf(stderr, "[DAEMON] promoteToMaster: Discovering existing processes...\n");
            fflush(stderr);
            discoverExistingProcesses();
            fprintf(stderr, "[DAEMON] promoteToMaster: Finished discovering existing processes\n");
            fflush(stderr);
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception discovering processes: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception discovering processes: %1").arg(e.what()));
            }
            // 继续执行，即使进程发现失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception discovering processes\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception discovering processes");
            }
            // 继续执行，即使进程发现失败
        }
        
        // 启动IPC服务器（如果还没有启动）
        try {
            if (m_ipcServer) {
                // 检查 ipcServer() 是否返回有效指针
                IPCServer* ipcServer = m_ipcServer->ipcServer();
                if (!ipcServer || !ipcServer->isListening()) {
                    fprintf(stderr, "[DAEMON] promoteToMaster: IPC server not listening, starting...\n");
                    fflush(stderr);
                    if (m_connectionStatusModel) {
                        m_ipcServer->setConnectionStatusModel(m_connectionStatusModel);
                    }
                    if (!m_ipcServer->start()) {
                        fprintf(stderr, "[DAEMON] promoteToMaster: Failed to start daemon IPC server after promotion\n");
                        fflush(stderr);
                        m_logger->error("Failed to start daemon IPC server after promotion");
                    } else {
                        fprintf(stderr, "[DAEMON] promoteToMaster: IPC server started after promotion\n");
                        fflush(stderr);
                        m_logger->info("IPC server started after promotion");
                    }
                } else {
                    fprintf(stderr, "[DAEMON] promoteToMaster: IPC server already listening\n");
                    fflush(stderr);
                    m_logger->info("IPC server already listening after promotion");
                }
            } else {
                fprintf(stderr, "[DAEMON] promoteToMaster: m_ipcServer is null!\n");
                fflush(stderr);
                m_logger->error("m_ipcServer is null in promoteToMaster");
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception starting IPC server: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception starting IPC server: %1").arg(e.what()));
            }
            // 继续执行，即使IPC服务器启动失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception starting IPC server\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception starting IPC server");
            }
            // 继续执行，即使IPC服务器启动失败
        }
        
        // 启动心跳服务器（如果还没有启动）
        try {
            if (m_heartbeatServer && m_ipcServer) {
                IPCServer* ipcServer = m_ipcServer->ipcServer();
                if (!ipcServer) {
                    fprintf(stderr, "[DAEMON] promoteToMaster: ipcServer() returned null, cannot start heartbeat server\n");
                    fflush(stderr);
                    m_logger->warning("IPC server instance is null, cannot start heartbeat server");
                } else if (!ipcServer->isListening()) {
                    fprintf(stderr, "[DAEMON] promoteToMaster: IPC server not listening, cannot start heartbeat server\n");
                    fflush(stderr);
                    m_logger->warning("IPC server not listening, cannot start heartbeat server");
                } else {
                    // 重新启动心跳服务器（如果之前没有启动）
                    fprintf(stderr, "[DAEMON] promoteToMaster: Starting heartbeat server...\n");
                    fflush(stderr);
                    m_heartbeatServer->stop();  // 先停止（如果正在运行）
                    if (!m_heartbeatServer->start(ipcServer)) {
                        fprintf(stderr, "[DAEMON] promoteToMaster: Failed to start heartbeat server after promotion\n");
                        fflush(stderr);
                        m_logger->error("Failed to start heartbeat server after promotion");
                    } else {
                        fprintf(stderr, "[DAEMON] promoteToMaster: Heartbeat server started after promotion\n");
                        fflush(stderr);
                        m_logger->info("Heartbeat server started after promotion");
                        refreshHeartbeatMonitoredNames();
                    }
                }
            } else {
                fprintf(stderr, "[DAEMON] promoteToMaster: m_heartbeatServer or m_ipcServer is null\n");
                fflush(stderr);
                if (m_logger) {
                    m_logger->warning("m_heartbeatServer or m_ipcServer is null in promoteToMaster");
                }
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception starting heartbeat server: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception starting heartbeat server: %1").arg(e.what()));
            }
            // 继续执行，即使心跳服务器启动失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception starting heartbeat server\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception starting heartbeat server");
            }
            // 继续执行，即使心跳服务器启动失败
        }
        
        // 启动系统监控
        try {
            if (m_systemMonitor) {
                m_systemMonitor->stop();  // 先停止（如果正在运行）
                m_systemMonitor->start(m_context->config().monitor().checkIntervalMs);
                m_logger->info("System monitor started after promotion");
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception starting system monitor: %s\n", e.what());
            fflush(stderr);
            m_logger->error(QString("Exception starting system monitor: %1").arg(e.what()));
            // 继续执行，即使系统监控启动失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception starting system monitor\n");
            fflush(stderr);
            m_logger->error("Unknown exception starting system monitor");
            // 继续执行，即使系统监控启动失败
        }
        
        // 启动性能监控定时器
        try {
            if (m_performanceUpdateTimer) {
                m_performanceUpdateTimer->start();
                m_logger->info("Performance update timer started after promotion");
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception starting performance timer: %s\n", e.what());
            fflush(stderr);
            m_logger->error(QString("Exception starting performance timer: %1").arg(e.what()));
            // 继续执行，即使性能定时器启动失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception starting performance timer\n");
            fflush(stderr);
            m_logger->error("Unknown exception starting performance timer");
            // 继续执行，即使性能定时器启动失败
        }
        
        // 启动状态机
        try {
            if (m_fsm) {
                fprintf(stderr, "[DAEMON] promoteToMaster: Checking FSM state...\n");
                fflush(stderr);
                // 检查状态机是否在运行（通过检查当前状态名称）
                QString currentState;
                try {
                    currentState = m_fsm->currentStateName();
                    fprintf(stderr, "[DAEMON] promoteToMaster: FSM currentStateName() returned: '%s'\n", 
                            currentState.toUtf8().constData());
                    fflush(stderr);
                } catch (const std::exception& e) {
                    fprintf(stderr, "[DAEMON] promoteToMaster: exception calling currentStateName(): %s\n", e.what());
                    fflush(stderr);
                    currentState = "";  // 假设未运行
                } catch (...) {
                    fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception calling currentStateName()\n");
                    fflush(stderr);
                    currentState = "";  // 假设未运行
                }
                
                if (currentState.isEmpty() || currentState == "None") {
                    // 状态机未运行，启动它
                    fprintf(stderr, "[DAEMON] promoteToMaster: Starting FSM...\n");
                    fflush(stderr);
                    if (!m_fsm->start()) {
                        fprintf(stderr, "[DAEMON] promoteToMaster: Failed to start FSM after promotion\n");
                        fflush(stderr);
                        m_logger->error("Failed to start FSM after promotion");
                    } else {
                        fprintf(stderr, "[DAEMON] promoteToMaster: FSM started successfully\n");
                        fflush(stderr);
                        m_logger->info("FSM started after promotion");
                    }
                } else {
                    fprintf(stderr, "[DAEMON] promoteToMaster: FSM already running (state: %s)\n", 
                            currentState.toUtf8().constData());
                    fflush(stderr);
                    m_logger->info(QString("FSM already running (state: %1) after promotion").arg(currentState));
                }
            } else {
                fprintf(stderr, "[DAEMON] promoteToMaster: m_fsm is null!\n");
                fflush(stderr);
                m_logger->error("m_fsm is null in promoteToMaster");
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception starting FSM: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception starting FSM: %1").arg(e.what()));
            }
            // 继续执行，即使FSM启动失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception starting FSM\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception starting FSM");
            }
            // 继续执行，即使FSM启动失败
        }
        
        // 检查并启动GUI(primary)进程
        try {
            checkAndStartPrimary();
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception in checkAndStartPrimary: %s\n", e.what());
            fflush(stderr);
            m_logger->error(QString("Exception in checkAndStartPrimary: %1").arg(e.what()));
            // 继续执行，即使primary启动失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception in checkAndStartPrimary\n");
            fflush(stderr);
            m_logger->error("Unknown exception in checkAndStartPrimary");
            // 继续执行，即使primary启动失败
        }
        
        // 恢复连接状态面板（仅 showUi 模式）
        try {
            if (m_showUi) showConnectionStatusWindow();
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] promoteToMaster: exception in showConnectionStatusWindow: %s\n", e.what());
            fflush(stderr);
            m_logger->error(QString("Exception in showConnectionStatusWindow: %1").arg(e.what()));
            // 继续执行，即使窗口显示失败
        } catch (...) {
            fprintf(stderr, "[DAEMON] promoteToMaster: unknown exception in showConnectionStatusWindow\n");
            fflush(stderr);
            m_logger->error("Unknown exception in showConnectionStatusWindow");
            // 继续执行，即使窗口显示失败
        }
        
        // slave 提升为 master 后，需启动新的 slave daemon 以保持主备冗余
        startSlaveDaemon();
        m_logger->info("Started new slave daemon after promotion");
        
        m_logger->info("Slave daemon successfully promoted to master");
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] promoteToMaster: outer exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Outer exception in promoteToMaster: %1").arg(e.what()));
        }
        // 即使发生异常，也不要让进程崩溃
    } catch (...) {
        fprintf(stderr, "[DAEMON] promoteToMaster: unknown outer exception\n");
        fflush(stderr);
        if (m_logger) {
            m_logger->error("Unknown outer exception in promoteToMaster");
        }
        // 即使发生异常，也不要让进程崩溃
    }
}

void Supervisor::checkAndStartPrimary()
{
    if (!m_context || !m_context->isMasterDaemon()) {
        return;
    }

    QString primaryName;
    for (const auto& config : m_context->processConfigs()) {
        if (!config.enabled)
            continue;
        if (config.processRole.compare(QStringLiteral("primary"), Qt::CaseInsensitive) == 0) {
            primaryName = config.name;
            break;
        }
    }

    if (primaryName.isEmpty()) {
        if (m_logger) {
            m_logger->warning("checkAndStartPrimary: no enabled process with processRole=primary in processes.json");
        }
        return;
    }

    if (isChildProcessRunning(primaryName)) {
        if (m_logger) {
            m_logger->info(QStringLiteral("checkAndStartPrimary: primary process %1 is already running").arg(primaryName));
        }
        return;
    }

    if (m_logger) {
        m_logger->info(QStringLiteral("checkAndStartPrimary: starting primary process %1").arg(primaryName));
    }
    startProcess(primaryName, QCoreApplication::applicationFilePath());
}

void Supervisor::killSlaveDaemonProcesses()
{
    qint64 currentPid = QCoreApplication::applicationPid();
    const QString exeName = daemonExeFileName();
#ifdef Q_OS_WIN
    HANDLE hSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (hSnapshot == INVALID_HANDLE_VALUE) {
        if (m_logger) {
            m_logger->warning("killSlaveDaemonProcesses: CreateToolhelp32Snapshot failed");
        }
        return;
    }

    PROCESSENTRY32W pe32;
    pe32.dwSize = sizeof(PROCESSENTRY32W);

    if (Process32FirstW(hSnapshot, &pe32)) {
        do {
            QString currentProcessName = QString::fromWCharArray(pe32.szExeFile);
            if (currentProcessName.compare(exeName, Qt::CaseInsensitive) == 0) {
                DWORD pid = pe32.th32ProcessID;
                if (static_cast<qint64>(pid) != currentPid) {
                    HANDLE hProcess = OpenProcess(PROCESS_TERMINATE, FALSE, pid);
                    if (hProcess != NULL) {
                        if (TerminateProcess(hProcess, 0)) {
                            if (m_logger) {
                                m_logger->info(QString("Terminated slave daemon PID: %1").arg(pid));
                            }
                        }
                        CloseHandle(hProcess);
                    }
                }
            }
        } while (Process32NextW(hSnapshot, &pe32));
    }

    CloseHandle(hSnapshot);
#else
    QProcess process;
    process.start(QStringLiteral("pgrep"), QStringList() << QStringLiteral("-x")
                  << QFileInfo(QCoreApplication::applicationFilePath()).baseName());
    if (!process.waitForFinished(500)) {
        return;
    }
    QByteArray output = process.readAllStandardOutput().trimmed();
    if (output.isEmpty()) {
        return;
    }
    for (const QByteArray& pidStr : output.split('\n')) {
        bool ok;
        qint64 pid = pidStr.trimmed().toLongLong(&ok);
        if (ok && pid != currentPid && pid > 0) {
            if (kill(static_cast<pid_t>(pid), SIGTERM) == 0 && m_logger) {
                m_logger->info(QString("Sent SIGTERM to slave daemon PID: %1").arg(pid));
            }
        }
    }
#endif
}

void Supervisor::findDaemonProcesses(qint64& masterPid, qint64& slavePid)
{
    masterPid = 0;
    slavePid = 0;
    qint64 currentPid = QCoreApplication::applicationPid();
    const QString exeName = daemonExeFileName();

    // 收集已注册的业务子进程 PID（见 processes.json），排除它们
    QSet<qint64> childPids;
    if (m_registry) {
        const QList<ProcessConfigDef> configs = m_context ? m_context->processConfigs() : QList<ProcessConfigDef>{};
        for (const auto& entry : m_registry->getAllProcesses()) {
            if (!::isDaemonSelfProcessName(entry.name, configs)) {
                childPids.insert(entry.osPid);
            }
        }
    }

#ifdef Q_OS_WIN
    HANDLE hSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (hSnapshot == INVALID_HANDLE_VALUE) {
        return;
    }

    PROCESSENTRY32W pe32;
    pe32.dwSize = sizeof(PROCESSENTRY32W);
    QList<qint64> daemonPids;

    if (Process32FirstW(hSnapshot, &pe32)) {
        do {
            QString processName = QString::fromWCharArray(pe32.szExeFile);
            if (processName.compare(exeName, Qt::CaseInsensitive) == 0) {
                qint64 pid = static_cast<qint64>(pe32.th32ProcessID);
                if (pid != currentPid && !childPids.contains(pid)) {
                    daemonPids.append(pid);
                } else if (pid == currentPid) {
                    masterPid = pid;
                }
            }
        } while (Process32NextW(hSnapshot, &pe32));
    }

    CloseHandle(hSnapshot);

    // 如果当前进程是master，第一个其他daemon进程是slave（排除子进程后）
    if (masterPid == currentPid && daemonPids.size() >= 1) {
        slavePid = daemonPids[0];
    } else if (masterPid == 0 && daemonPids.size() >= 1) {
        masterPid = daemonPids[0];
        if (daemonPids.size() >= 2) {
            slavePid = daemonPids[1];
        }
    }
#else
    // Linux/Mac: 使用pgrep查找所有daemon进程
    QProcess process;
    process.start(QStringLiteral("pgrep"), QStringList() << QStringLiteral("-f")
                  << QFileInfo(QCoreApplication::applicationFilePath()).baseName());
    if (process.waitForFinished(1000)) {
        QByteArray output = process.readAllStandardOutput().trimmed();
        QStringList pidStrs = QString::fromUtf8(output).split('\n', Qt::SkipEmptyParts);
        QList<qint64> daemonPids;
        for (const QString& pidStr : pidStrs) {
            bool ok;
            qint64 pid = pidStr.trimmed().toLongLong(&ok);
            if (ok && pid > 0 && !childPids.contains(pid)) {
                if (pid == currentPid) {
                    masterPid = pid;
                } else {
                    daemonPids.append(pid);
                }
            }
        }
        if (masterPid == currentPid && daemonPids.size() >= 1) {
            slavePid = daemonPids[0];
        } else if (masterPid == 0 && daemonPids.size() >= 1) {
            masterPid = daemonPids[0];
            if (daemonPids.size() >= 2) {
                slavePid = daemonPids[1];
            }
        }
    }
#endif
}

void Supervisor::updateDaemonPerformance()
{
    // 如果正在关闭，停止更新
    if (m_shuttingDown || (m_context && m_context->isShuttingDown())) {
        if (m_performanceUpdateTimer && m_performanceUpdateTimer->isActive()) {
            m_performanceUpdateTimer->stop();
        }
        return;
    }
    
    if (!m_context || !m_context->isMasterDaemon() || !m_connectionStatusModel) {
        return;
    }

    // 更新 daemon self master/slave 的 PID
    qint64 masterPid = 0, slavePid = 0;
    findDaemonProcesses(masterPid, slavePid);
    
    if (masterPid == 0) {
        masterPid = QCoreApplication::applicationPid();
    }

    const QString masterName = daemonSelfMasterName();
    const QString slaveName = daemonSelfSlaveName();
    
    if (masterPid > 0) {
        m_daemonPids[masterName] = masterPid;
    }
    if (slavePid > 0) {
        m_daemonPids[slaveName] = slavePid;
    }

    const QStringList daemonNames = {masterName, slaveName};
    
    for (const QString& daemonName : daemonNames) {
        if (!m_daemonPids.contains(daemonName) || m_daemonPids[daemonName] <= 0) {
            if (daemonName == slaveName) {
                // slave可能不存在，这是正常的
                m_connectionStatusModel->updateStatus(daemonName, "Disconnected");
            }
            continue;
        }

        qint64 pid = m_daemonPids[daemonName];
        
        // 获取或创建性能监控器
        ProcessPerformanceMonitor* monitor = nullptr;
        if (!m_performanceMonitors.contains(daemonName)) {
            monitor = new ProcessPerformanceMonitor(this);
            monitor->startMonitoring(pid, 2000);
            m_performanceMonitors[daemonName] = monitor;
        } else {
            monitor = m_performanceMonitors[daemonName];
            // 检查PID是否变化
            qint64 oldPid = m_daemonPids.value(daemonName, 0);
            if (oldPid != pid && monitor) {
                monitor->stopMonitoring();
                monitor->startMonitoring(pid, 2000);
            }
        }
        
        // 直接获取当前性能数据
        if (monitor) {
            double cpuUsage = monitor->getCpuUsage(pid);
            double memoryUsageMB = monitor->getMemoryUsageMB(pid);
            QString timestamp = QDateTime::currentDateTime().toString("hh:mm:ss");
            m_connectionStatusModel->updateStatus(daemonName, "Connected", timestamp);
            m_connectionStatusModel->updatePerformance(daemonName, pid, cpuUsage, memoryUsageMB);
        }
    }

    // 更新已配置业务子进程的性能数据
    for (auto it = m_childPids.constBegin(); it != m_childPids.constEnd(); ++it) {
        const QString& processName = it.key();
        qint64 pid = it.value();
        ProcessPerformanceMonitor* monitor = m_performanceMonitors.value(processName);
        if (monitor && pid > 0) {
            double cpuUsage = monitor->getCpuUsage(pid);
            double memoryUsageMB = monitor->getMemoryUsageMB(pid);
            QString timestamp = QDateTime::currentDateTime().toString("hh:mm:ss");
            m_connectionStatusModel->updateStatus(processName, "Connected", timestamp);
            m_connectionStatusModel->updatePerformance(processName, pid, cpuUsage, memoryUsageMB);
        }
    }
}

void Supervisor::shutdownAllProcesses()
{
    if (!m_context || !m_context->isMasterDaemon()) {
        return;
    }

    if (m_logger) {
        m_logger->info("Shutdown all: stopping slave daemon, business processes (reverse startupOrder), then exiting");
    }
    
    // 设置关闭标志，禁用自动重启
    m_shuttingDown = true;
    if (m_context) {
        m_context->setShuttingDown(true);
    }
    fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Set m_shuttingDown=true to disable auto-restart\n");
    fflush(stderr);
    
    // 停止心跳超时检测，避免触发恢复流程
    if (m_heartbeatServer) {
        fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Stopping heartbeat server\n");
        fflush(stderr);
        m_heartbeatServer->stop();
    }
    
    // 停止性能更新定时器
    if (m_performanceUpdateTimer && m_performanceUpdateTimer->isActive()) {
        fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Stopping performance update timer\n");
        fflush(stderr);
        m_performanceUpdateTimer->stop();
    }
    
    // 停止FSM，避免处理事件
    if (m_fsm) {
        fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Stopping FSM\n");
        fflush(stderr);
        // FSM没有stop方法，但我们可以通过停止状态机来防止事件处理
        // 实际上，由于我们已经设置了shuttingDown标志，FSM状态应该会检查这个标志
    }

    // 1. 关闭 slave daemon
    killSlaveDaemonProcesses();

    // 2. 按 startupOrder 逆序停止业务子进程（完全由 processes.json 决定）
    QList<ProcessConfigDef> childConfigs;
    for (const auto& pc : m_context->processConfigs()) {
        if (!pc.enabled)
            continue;
        if (isDaemonSelfProcessName(pc.name))
            continue;
        childConfigs.append(pc);
    }
    std::sort(childConfigs.begin(), childConfigs.end(), [](const ProcessConfigDef& a, const ProcessConfigDef& b) {
        return a.startupOrder > b.startupOrder;
    });
    for (const auto& pc : childConfigs) {
        stopProcess(pc.name);
    }

    // 关闭QML窗口（如果存在），允许应用程序退出
    if (m_qmlEngine) {
        fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Closing QML window\n");
        fflush(stderr);
        try {
            // 设置关闭标志，通知QML窗口允许关闭
            if (m_qmlEngine->rootContext()) {
                m_qmlEngine->rootContext()->setContextProperty("isShuttingDown", true);
            }
            
            for (QObject* obj : m_qmlEngine->rootObjects()) {
                if (QQuickWindow* window = qobject_cast<QQuickWindow*>(obj)) {
                    fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Closing window\n");
                    fflush(stderr);
                    // 直接关闭窗口
                    window->close();
                    break;
                }
            }
            // 删除QML引擎前将模型挂回 Supervisor，与 destroyConnectionStatusQml 一致
            destroyConnectionStatusQml();
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: exception closing window: %s\n", e.what());
            fflush(stderr);
        } catch (...) {
            fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: unknown exception closing window\n");
            fflush(stderr);
        }
    }
    
    // 停止所有性能监控器
    fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Stopping all performance monitors\n");
    fflush(stderr);
    for (auto it = m_performanceMonitors.begin(); it != m_performanceMonitors.end(); ++it) {
        if (it.value()) {
            try {
                it.value()->stopMonitoring();
                it.value()->deleteLater();
            } catch (...) {
                // 忽略异常
            }
        }
    }
    m_performanceMonitors.clear();
    m_childPids.clear();

    // 停止系统监控
    if (m_systemMonitor) {
        fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Stopping system monitor\n");
        fflush(stderr);
        try {
            m_systemMonitor->stop();
        } catch (...) {
            // 忽略异常
        }
    }
    
    // 3. 延迟退出 master daemon，确保进程已清理
    QTimer::singleShot(500, qApp, [this]() {
        fprintf(stderr, "[DAEMON] Supervisor::shutdownAllProcesses: Quitting application\n");
        fflush(stderr);
        // 使用exit(0)而不是quit()，确保立即退出
        QCoreApplication::exit(0);
    });
}

void Supervisor::destroyConnectionStatusQml()
{
    teardownConnectionStatusQml(false);
}

void Supervisor::teardownConnectionStatusQml(bool synchronousEngineDestroy)
{
    fprintf(stderr,
            "[DAEMON] teardownConnectionStatusQml: syncDestroy=%d appI18n=%p bridge=%p engine=%p connModel=%p thread=%p\n",
            synchronousEngineDestroy ? 1 : 0, static_cast<void*>(m_appI18n),
            static_cast<void*>(m_supervisorQmlBridge), static_cast<void*>(m_qmlEngine),
            static_cast<void*>(m_connectionStatusModel), static_cast<void*>(QThread::currentThread()));
    fflush(stderr);
    delete m_appI18n;
    m_appI18n = nullptr;
    delete m_supervisorQmlBridge;
    m_supervisorQmlBridge = nullptr;
    if (!m_qmlEngine)
        return;
    /* 模型不挂引擎为父时，引擎析构不会 delete 模型；保持指针有效直至下次 show 或 Supervisor 销毁 */
    QQmlApplicationEngine* eng = m_qmlEngine;
    m_qmlEngine = nullptr;
    fprintf(stderr, "[DAEMON] teardownConnectionStatusQml: %s QQmlApplicationEngine ptr=%p\n",
            synchronousEngineDestroy ? "delete engine now" : "engine->deleteLater()",
            static_cast<void*>(eng));
    fflush(stderr);
    if (synchronousEngineDestroy)
        delete eng;
    else
        eng->deleteLater();
}

void Supervisor::restartProcessByName(const QString& processName)
{
    if (!m_context || !m_context->isMasterDaemon()) {
        if (m_logger) {
            m_logger->warning("restartProcessByName: not master daemon");
        }
        return;
    }

    if (m_logger) {
        m_logger->info(QString("Restarting process by name: %1").arg(processName));
    }

    restartProcess(processName);
}

void Supervisor::startProcessByName(const QString& processName)
{
    if (!m_context || !m_context->isMasterDaemon())
        return;
    if (isDaemonSelfProcessName(processName))
        return;
    const QString daemonPath = QCoreApplication::applicationFilePath();
    startProcess(processName, daemonPath);
}

void Supervisor::stopProcessByName(const QString& processName)
{
    if (!m_context || !m_context->isMasterDaemon())
        return;
    if (isDaemonSelfProcessName(processName))
        return;
    stopProcess(processName);
}

void Supervisor::setProcessUiVisible(const QString& processName, bool visible)
{
    if (!m_context || !m_context->isMasterDaemon())
        return;

    if (isDaemonSelfMasterName(processName)) {
        bool handled = false;
        if (m_qmlEngine) {
            const auto roots = m_qmlEngine->rootObjects();
            for (QObject* obj : roots) {
                if (auto* w = qobject_cast<QQuickWindow*>(obj)) {
                    if (visible) {
                        w->showNormal();
                        w->raise();
                        w->requestActivate();
                    } else {
                        w->showMinimized();
                    }
                    handled = true;
                    break;
                }
            }
        }
        if (visible && !handled)
            showConnectionStatusWindow();
    } else if (isConfiguredBusinessChild(processName)) {
        if (m_ipcServer)
            m_ipcServer->sendUiVisibilityToProcess(processName, visible);
    } else if (isDaemonSelfSlaveName(processName)) {
        const QString slaveName = daemonSelfSlaveName();
        const qint64 pid = m_daemonPids.value(slaveName, 0);
        if (pid > 0)
            ProcessWindowVisibility::applyToProcess(pid, visible);
    }

    if (m_connectionStatusModel)
        m_connectionStatusModel->setUiVisibleForProcess(processName, visible);
}

void Supervisor::showConnectionStatusWindow()
{
    try {
        if (!m_context || !m_context->isMasterDaemon()) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: not master daemon or context null\n");
            fflush(stderr);
            return;
        }

        fprintf(stderr, "[DAEMON] showConnectionStatusWindow: entry\n");
        fflush(stderr);

        // 如果窗口已经存在，直接返回
        if (m_qmlEngine && !m_qmlEngine->rootObjects().isEmpty()) {
            // 检查窗口是否仍然存在
            bool windowExists = false;
            try {
                for (QObject* obj : m_qmlEngine->rootObjects()) {
                    if (QQuickWindow* window = qobject_cast<QQuickWindow*>(obj)) {
                        if (window->isVisible()) {
                            windowExists = true;
                            window->raise();
                            window->requestActivate();
                            break;
                        }
                    }
                }
            } catch (...) {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: exception checking existing window\n");
                fflush(stderr);
            }
            if (windowExists) {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: window already exists\n");
                fflush(stderr);
                if (m_logger) {
                    m_logger->info("Connection status window already exists and is visible");
                }
                return;
            }
        }

        fprintf(stderr, "[DAEMON] showConnectionStatusWindow: creating new window\n");
        fflush(stderr);

        // 创建新的QML引擎
        destroyConnectionStatusQml();
        
        try {
            m_qmlEngine = new QQmlApplicationEngine();
            // ConnectionStatus.qml imports application QML modules from the executable directory.
            m_qmlEngine->addImportPath(QCoreApplication::applicationDirPath());
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: exception creating QML engine: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception creating QML engine: %1").arg(e.what()));
            }
            return;
        } catch (...) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: unknown exception creating QML engine\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception creating QML engine");
            }
            return;
        }
        
        if (!m_connectionStatusModel) {
            try {
                m_connectionStatusModel = new ConnectionStatusModel(nullptr);
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: ConnectionStatusModel created\n");
                fflush(stderr);
            } catch (const std::exception& e) {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: exception creating ConnectionStatusModel: %s\n", e.what());
                fflush(stderr);
                if (m_logger) {
                    m_logger->error(QString("Exception creating ConnectionStatusModel: %1").arg(e.what()));
                }
                destroyConnectionStatusQml();
                return;
            } catch (...) {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: unknown exception creating ConnectionStatusModel\n");
                fflush(stderr);
                if (m_logger) {
                    m_logger->error("Unknown exception creating ConnectionStatusModel");
                }
                destroyConnectionStatusQml();
                return;
            }
        }
        
        try {
            if (m_connectionStatusModel && !m_context->processConfigs().isEmpty()) {
                m_connectionStatusModel->setProcessConfigs(m_context->processConfigs());
            }
            /* 勿 parent 到引擎：QML 对 QAbstractListModel 的线程/场景图处理会 moveToThread，有 parent 时触发
             * “Cannot move objects with a parent” 并可能导致不稳定。CppOwnership + 无父对象，由 Supervisor 析构链管理。 */
            if (m_connectionStatusModel) {
                m_connectionStatusModel->setParent(nullptr);
                QQmlEngine::setObjectOwnership(m_connectionStatusModel, QQmlEngine::CppOwnership);
            }
            m_qmlEngine->rootContext()->setContextProperty("connectionModel",
                static_cast<QObject*>(m_connectionStatusModel));
            m_supervisorQmlBridge = new SupervisorQmlBridge(this, nullptr);
            QQmlEngine::setObjectOwnership(m_supervisorQmlBridge, QQmlEngine::CppOwnership);
            m_qmlEngine->rootContext()->setContextProperty("supervisor", m_supervisorQmlBridge);
            // 设置关闭标志，允许QML窗口在关闭时退出应用程序
            m_qmlEngine->rootContext()->setContextProperty("isShuttingDown", false);

            AppI18n::installTranslators(qApp, AppI18n::resolvedLocale());
            m_appI18n = new AppI18nController(m_qmlEngine, nullptr);
            QQmlEngine::setObjectOwnership(m_appI18n, QQmlEngine::CppOwnership);
            m_qmlEngine->rootContext()->setContextProperty(QStringLiteral("appI18n"), m_appI18n);

            fprintf(stderr,
                    "[DAEMON][ctx-affinity] connectionModel ptr=%p parent=%p parentClass=%s thread=%p\n",
                    static_cast<void*>(m_connectionStatusModel),
                    m_connectionStatusModel ? static_cast<void*>(m_connectionStatusModel->parent()) : nullptr,
                    (m_connectionStatusModel && m_connectionStatusModel->parent())
                        ? m_connectionStatusModel->parent()->metaObject()->className()
                        : "(none)",
                    m_connectionStatusModel ? static_cast<void*>(m_connectionStatusModel->thread()) : nullptr);
            fprintf(stderr,
                    "[DAEMON][ctx-affinity] supervisorBridge ptr=%p parent=%p thread=%p\n",
                    static_cast<void*>(m_supervisorQmlBridge),
                    m_supervisorQmlBridge ? static_cast<void*>(m_supervisorQmlBridge->parent()) : nullptr,
                    m_supervisorQmlBridge ? static_cast<void*>(m_supervisorQmlBridge->thread()) : nullptr);
            fprintf(stderr,
                    "[DAEMON][ctx-affinity] appI18n ptr=%p parent=%p thread=%p engine=%p mainThread=%p\n",
                    static_cast<void*>(m_appI18n),
                    m_appI18n ? static_cast<void*>(m_appI18n->parent()) : nullptr,
                    m_appI18n ? static_cast<void*>(m_appI18n->thread()) : nullptr,
                    static_cast<void*>(m_qmlEngine), static_cast<void*>(QThread::currentThread()));
            fflush(stderr);
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: exception setting context properties: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception setting context properties: %1").arg(e.what()));
            }
            destroyConnectionStatusQml();
            return;
        } catch (...) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: unknown exception setting context properties\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception setting context properties");
            }
            destroyConnectionStatusQml();
            return;
        }
        
        // 优先从可执行文件目录加载，便于开发时修改 QML 无需重新编译
        QString fallback = QDir(QCoreApplication::applicationDirPath())
            .absoluteFilePath(QStringLiteral("ui/ConnectionStatus.qml"));
        try {
            if (QFileInfo::exists(fallback)) {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: Loading QML from: %s\n", fallback.toUtf8().constData());
                fflush(stderr);
                if (m_logger) {
                    m_logger->info(QString("Loading QML from: %1").arg(fallback));
                }
                m_qmlEngine->load(QUrl::fromLocalFile(fallback));
            } else {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: QML file not found at fallback path, loading from qrc\n");
                fflush(stderr);
                if (m_logger) {
                    m_logger->info("QML file not found at fallback path, loading from qrc");
                }
            }
            
            if (m_qmlEngine->rootObjects().isEmpty()) {
                fprintf(stderr, "[DAEMON] showConnectionStatusWindow: Loading QML from qrc\n");
                fflush(stderr);
                m_qmlEngine->load(QUrl(QStringLiteral(":/ui/ConnectionStatus.qml")));
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: exception loading QML: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception loading QML: %1").arg(e.what()));
            }
            destroyConnectionStatusQml();
            return;
        } catch (...) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: unknown exception loading QML\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception loading QML");
            }
            destroyConnectionStatusQml();
            return;
        }
        
        if (m_qmlEngine->rootObjects().isEmpty()) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: Failed to load QML\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Failed to load ConnectionStatus.qml (tried " + fallback + " and qrc)");
            }
            destroyConnectionStatusQml();
            return;
        }
        
        // 确保窗口显示
        try {
            for (QObject* obj : m_qmlEngine->rootObjects()) {
                if (QQuickWindow* window = qobject_cast<QQuickWindow*>(obj)) {
                    window->show();
                    window->raise();
                    window->requestActivate();
                    fprintf(stderr, "[DAEMON] showConnectionStatusWindow: Window shown\n");
                    fflush(stderr);
                    break;
                }
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: exception showing window: %s\n", e.what());
            fflush(stderr);
            if (m_logger) {
                m_logger->error(QString("Exception showing window: %1").arg(e.what()));
            }
            // 即使显示窗口失败，也继续
        } catch (...) {
            fprintf(stderr, "[DAEMON] showConnectionStatusWindow: unknown exception showing window\n");
            fflush(stderr);
            if (m_logger) {
                m_logger->error("Unknown exception showing window");
            }
            // 即使显示窗口失败，也继续
        }
        
        fprintf(stderr, "[DAEMON] showConnectionStatusWindow: done\n");
        fflush(stderr);
        if (m_logger) {
            m_logger->info("Connection status window created and shown");
        }
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] showConnectionStatusWindow: outer exception: %s\n", e.what());
        fflush(stderr);
        if (m_logger) {
            m_logger->error(QString("Outer exception in showConnectionStatusWindow: %1").arg(e.what()));
        }
        // 即使发生异常，也不要让进程崩溃
    } catch (...) {
        fprintf(stderr, "[DAEMON] showConnectionStatusWindow: unknown outer exception\n");
        fflush(stderr);
        if (m_logger) {
            m_logger->error("Unknown outer exception in showConnectionStatusWindow");
        }
        // 即使发生异常，也不要让进程崩溃
    }
}

QString Supervisor::pollProcessLog(const QString& processName)
{
    if (processName.isEmpty())
        return {};

    auto resolveLogDir = [&]() -> QString {
        char buf[4096] = { 0 };
        const int r = Logger_GetLogDirectory(buf, sizeof(buf));
        if (r == LOGGER_OK) {
            const QString dir = QString::fromUtf8(buf).trimmed();
            if (!dir.isEmpty())
                return dir;
        }
        QString fallback = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/logs";
        if (fallback.isEmpty())
            fallback = QDir::currentPath() + "/logs";
        return fallback;
    };

    auto resolveLatestLogFile = [&](const QString&) -> QString {
        const QString logDir = resolveLogDir();
        QDir dir(logDir);

        if (!dir.exists())
            return {};

        QFileInfoList files = dir.entryInfoList(QStringList{ "*.log" }, QDir::Files, QDir::Time);
        if (files.isEmpty())
            return {};

        std::sort(files.begin(), files.end(), [](const QFileInfo& a, const QFileInfo& b) {
            return a.lastModified() > b.lastModified();
        });
        return files.first().absoluteFilePath();
    };

    auto extractProcessNameFromLogLine = [&](const QString& line) -> QString {
        if (line.isEmpty())
            return {};
        if (line[0] != QLatin1Char('['))
            return {};
        const int firstClose = line.indexOf(']');
        if (firstClose <= 0)
            return {};
        const int secondOpen = line.indexOf('[', firstClose + 1);
        if (secondOpen < 0)
            return {};
        const int secondClose = line.indexOf(']', secondOpen + 1);
        if (secondClose < 0)
            return {};
        return line.mid(secondOpen + 1, secondClose - secondOpen - 1).trimmed();
    };
    auto lineMatchesProcess = [&](const QString& line, const QString& targetProcess) -> bool {
        if (line.isEmpty() || targetProcess.isEmpty())
            return false;

        // 优先匹配标准 token 形式（如 [primary] / [daemon-master]）。
        if (line.contains(QStringLiteral("[%1]").arg(targetProcess), Qt::CaseInsensitive))
            return true;

        // 进程名常为 primary-host / device-host，落盘日志可能只写 [primary]、[device]
        const int dashIdx = targetProcess.indexOf(QLatin1Char('-'));
        if (dashIdx > 0) {
            const QString shortName = targetProcess.left(dashIdx);
            if (!shortName.isEmpty()
                && line.contains(QStringLiteral("[%1]").arg(shortName), Qt::CaseInsensitive)) {
                return true;
            }
        }

        // 兼容旧格式：第二段 [] 直接是进程名。
        const QString parsed = extractProcessNameFromLogLine(line);
        if (!parsed.isEmpty() && parsed.compare(targetProcess, Qt::CaseInsensitive) == 0)
            return true;

        // 短名与解析段一致（如日志 [primary] 与配置 primary-host）
        if (!parsed.isEmpty() && dashIdx > 0) {
            const QString shortName = targetProcess.left(dashIdx);
            if (parsed.compare(shortName, Qt::CaseInsensitive) == 0)
                return true;
        }

        // 兜底：某些日志格式将进程名放在正文里，避免“只显示切文件不显示内容”。
        if (line.contains(targetProcess, Qt::CaseInsensitive))
            return true;
        return false;
    };

    // 若切换进程：重置缓存与游标
    if (processName != m_logProcessName) {
        m_logProcessName = processName;
        m_currentLogFilePath.clear();
        m_logReadPos = 0;
        m_logBuffer.clear();
        m_logByteCarry.clear();
        m_logWarmupSkipFirstLine = false;
    }

    const QString latestPath = resolveLatestLogFile(processName);
    if (latestPath.isEmpty()) {
        if (m_logBuffer.isEmpty())
            m_logBuffer = QStringLiteral("日志文件未找到（进程：%1）。").arg(processName);
        return m_logBuffer;
    }

    // 每次轮询都检查是否切到新的日志文件（滚动新文件）
    if (m_currentLogFilePath != latestPath) {
        m_currentLogFilePath = latestPath;
        m_logReadPos = 0;
        m_logBuffer.clear();
        m_logByteCarry.clear();
        m_logWarmupSkipFirstLine = false;
        m_logBuffer = QStringLiteral("--- 切换日志文件: %1 ---\n").arg(QFileInfo(latestPath).fileName());
    }

    if (m_currentLogFilePath.isEmpty())
        return m_logBuffer;

    QFile f(m_currentLogFilePath);
    if (!f.open(QIODevice::ReadOnly))
        return m_logBuffer;

    const qint64 size = f.size();
    if (m_logReadPos == 0 && size > 0) {
        // 首次读取当前文件时，从文件尾部开始，避免一次性加载过大历史日志
        const qint64 initialBackBytes = 64 * 1024;
        m_logReadPos = std::max<qint64>(0, size - initialBackBytes);
        // 非从 0 偏移开始时，首段可能从半行起头；跳到第一个完整换行后再解析
        m_logWarmupSkipFirstLine = (m_logReadPos > 0);
    }
    if (size < m_logReadPos) {
        // 可能发生截断/重建（按新文件重新读）
        m_logReadPos = 0;
        m_logBuffer.clear();
        m_logByteCarry.clear();
        m_logWarmupSkipFirstLine = false;
    }

    if (!f.seek(m_logReadPos)) {
        f.close();
        return m_logBuffer;
    }

    QByteArray fromFile = f.readAll();
    const qint64 nReadRaw = fromFile.size();
    if (nReadRaw <= 0) {
        f.close();
        return m_logBuffer;
    }

    if (m_logWarmupSkipFirstLine) {
        m_logWarmupSkipFirstLine = false;
        const int fn = fromFile.indexOf('\n');
        if (fn >= 0) {
            fromFile = fromFile.mid(fn + 1);
        } else {
            // 窗口内没有换行：整段作为半行暂拼到 carry
            m_logByteCarry += fromFile;
            m_logReadPos += nReadRaw;
            f.close();
            return m_logBuffer;
        }
    }

    auto appendLineIfMatch = [&](const QByteArray& lineBa) {
        QByteArray t = lineBa;
        if (t.endsWith('\r'))
            t.chop(1);
        const QString line = QString::fromUtf8(t);
        if (lineMatchesProcess(line, m_logProcessName)) {
            m_logBuffer += line + QLatin1Char('\n');
            if (m_logBuffer.size() > kMaxLogChars)
                m_logBuffer = m_logBuffer.right(kMaxLogChars);
        }
    };

    QByteArray chunk = m_logByteCarry + fromFile;
    m_logByteCarry.clear();

    int i = 0;
    while (i < chunk.size()) {
        const int nl = chunk.indexOf('\n', i);
        if (nl < 0) {
            m_logByteCarry = chunk.mid(i);
            break;
        }
        appendLineIfMatch(chunk.mid(i, nl - i));
        i = nl + 1;
    }

    m_logReadPos += nReadRaw;

    f.close();
    return m_logBuffer;
}

QString Supervisor::daemonExeFileName()
{
    return QFileInfo(QCoreApplication::applicationFilePath()).fileName();
}

bool Supervisor::isDaemonSelfProcessName(const QString& name) const
{
    if (!m_context)
        return isDaemonProcessConfigName(name);
    return ::isDaemonSelfProcessName(name, m_context->processConfigs());
}

bool Supervisor::isDaemonSelfMasterName(const QString& name) const
{
    if (!m_context)
        return name == QLatin1String(DaemonDefaultNames::kSelfMaster)
            || name == QStringLiteral("daemon-master");
    const ProcessConfigDef* pc = findProcessConfigByName(m_context->processConfigs(), name);
    if (pc)
        return isDaemonSelfMasterConfig(*pc);
    return name == QLatin1String(DaemonDefaultNames::kSelfMaster)
        || name == QStringLiteral("daemon-master");
}

bool Supervisor::isDaemonSelfSlaveName(const QString& name) const
{
    if (!m_context)
        return name == QLatin1String(DaemonDefaultNames::kSelfSlave)
            || name == QStringLiteral("daemon-slave");
    const ProcessConfigDef* pc = findProcessConfigByName(m_context->processConfigs(), name);
    if (pc)
        return isDaemonSelfSlaveConfig(*pc);
    return name == QLatin1String(DaemonDefaultNames::kSelfSlave)
        || name == QStringLiteral("daemon-slave");
}

QString Supervisor::daemonSelfMasterName() const
{
    if (!m_context)
        return QString::fromLatin1(DaemonDefaultNames::kSelfMaster);
    return processNameForRole(QLatin1String(DaemonProcessRoles::kSelfMaster), m_context->processConfigs());
}

QString Supervisor::daemonSelfSlaveName() const
{
    if (!m_context)
        return QString::fromLatin1(DaemonDefaultNames::kSelfSlave);
    return processNameForRole(QLatin1String(DaemonProcessRoles::kSelfSlave), m_context->processConfigs());
}
