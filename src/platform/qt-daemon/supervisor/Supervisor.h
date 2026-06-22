#ifndef SUPERVISOR_H
#define SUPERVISOR_H

#include <QObject>
#include <QTimer>
#include <QProcess>
#include <QMap>
#include <QSet>
#include <QString>
#include "utils/ProcessLock.h"
#include "SupervisorContext.h"
#include "fsm/SupervisorFSM.h"
#include "heartbeat/HeartbeatServer.h"
#include "heartbeat/HeartbeatTracker.h"
#include "heartbeat/HeartbeatPolicy.h"
#include "heartbeat/HeartbeatTypes.h"
#include "ipc/DaemonIpcServer.h"
#include "monitor/SystemMonitor.h"
#include "monitor/ProcessMonitor.h"
#include "monitor/HealthReport.h"
#include "registry/ProcessRegistry.h"
#include "log/DaemonLogger.h"
#include "log/AuditLog.h"
#include "utils/ProcessPerformanceMonitor.h"

class SupervisorContext;
class SupervisorFSM;
class HeartbeatServer;
class HeartbeatTracker;
class HeartbeatPolicy;
class DaemonIpcServer;
class ConnectionStatusModel;
class SystemMonitor;
class ProcessMonitor;
class HealthReport;
class ProcessRegistry;
class DaemonLogger;
class AuditLog;
class QQmlApplicationEngine;
class AppI18nController;
class SupervisorQmlBridge;

/**
 * @brief 守护主控类（唯一对外入口）
 * 整合所有守护进程功能模块
 */
class Supervisor : public QObject
{
    Q_OBJECT

public:
    explicit Supervisor(QObject *parent = nullptr);
    ~Supervisor();

    bool initialize(bool showUi = true);  ///< showUi: 是否显示连接状态窗口，默认 true (showui)
    bool isMasterDaemon() const;
    bool isShuttingDown() const { return m_shuttingDown; }

    // 获取上下文（供其他模块访问）
    SupervisorContext* context() const { return m_context; }

    /// master daemon 下用于显示连接状态的模型，供 UI 绑定；slave daemon 为 nullptr
    ConnectionStatusModel* connectionStatusModel() const { return m_connectionStatusModel; }

    /// 全部关闭：杀 slave、再按配置 startupOrder 逆序停止业务子进程，最后退出 master daemon
    Q_INVOKABLE void shutdownAllProcesses();
    
    /// 重启指定进程（供QML调用）
    Q_INVOKABLE void restartProcessByName(const QString& processName);
    /// 启动指定进程（供QML调用）
    Q_INVOKABLE void startProcessByName(const QString& processName);
    /// 停止指定进程（供QML调用）
    Q_INVOKABLE void stopProcessByName(const QString& processName);

    /// 控制各进程业务界面显隐（processes.json 中的业务子进程走 IPC；daemon-master 最小化/还原；daemon-slave 走系统主窗口）
    Q_INVOKABLE void setProcessUiVisible(const QString& processName, bool visible);

    /// 按进程名称读取日志文件的增量（用于 QML 实时日志查看）
    /// @return 当前进程的日志缓存（包含历史），QML 直接显示即可
    Q_INVOKABLE QString pollProcessLog(const QString& processName);
    
    /// 创建并显示连接状态窗口（供slave转master时调用）
    void showConnectionStatusWindow();

private slots:
    // FSM信号处理
    void onStateChanged(const QString& stateName);
    void onProcessStartRequested(const QString& processName);
    void onProcessStopRequested(const QString& processName);
    void onProcessRestartRequested(const QString& processName);

    // 心跳信号处理
    void onHeartbeatReceived(const QString& processName, const HeartbeatPacket& packet);
    void onHeartbeatTimeout(const QString& processName);

    // IPC信号处理
    void onProcessRegisterRequested(const QString& processName, qint64 osPid);
    void onProcessControlRequested(const QString& processName, ProcessControlCommand command);

    // 监控信号处理
    void onProcessExited(const QString& processName, int exitCode, QProcess::ExitStatus exitStatus);
    void handleProcessExited(const QString& processName, int exitCode, QProcess::ExitStatus exitStatus);
    void onProcessStateChanged(const QString& processName, QProcess::ProcessState state);
    void onResourceWarning(const QString& resource, double value);

    // 进程注册信号处理
    void onProcessRegistered(const QString& processName);
    void onProcessUnregistered(const QString& processName);

private:
    void initializeComponents();
    void setupConnections();
    void startSlaveDaemon();
    void startBusinessProcesses();
    void startProcess(const QString& processName, const QString& executablePath);
    void stopProcess(const QString& processName);
    void restartProcess(const QString& processName);
    void killSlaveDaemonProcesses();
    void checkAndStartPrimary();
    void promoteToMaster();  // slave切换成master时调用，启动所有master服务
    void updateDaemonPerformance();
    void findDaemonProcesses(qint64& masterPid, qint64& slavePid);
    void refreshHeartbeatMonitoredNames();
    /// 将子进程上报名解析为 processes.json 中的 name（含 ipcAliases）
    QString resolveConfiguredProcessName(const QString& reportedName) const;
    /// 是否为已配置的非 daemon 业务子进程（用于 IPC 控制 UI 等）
    bool isConfiguredBusinessChild(const QString& processName) const;
    bool isDaemonSelfProcessName(const QString& name) const;
    bool isDaemonSelfMasterName(const QString& name) const;
    bool isDaemonSelfSlaveName(const QString& name) const;
    QString daemonSelfMasterName() const;
    QString daemonSelfSlaveName() const;
    /// 当前可执行文件名（来自 applicationFilePath，用于进程枚举）
    static QString daemonExeFileName();
    bool isProcessRunning(qint64 pid) const;
    bool isProcessRunningByName(const QString& executableName) const;
    qint64 findProcessPidByName(const QString& executableName) const;
    bool isChildProcessRunning(const QString& childName) const;  // 子进程（daemon.exe --child=name）是否在运行
    qint64 findChildProcessPid(const QString& childName) const; // 通过 PID 文件查找子进程 PID
    void discoverExistingProcesses();  // 发现并注册现有进程（在slave提升为master时调用）
    void destroyConnectionStatusQml();
    /// @param synchronousEngineDestroy 为 true 时同步 delete 引擎（仅析构等无事件循环场景）；为 false 时用 deleteLater，避免从 QML 槽内同步析构引擎
    void teardownConnectionStatusQml(bool synchronousEngineDestroy);

    // 核心组件
    SupervisorContext* m_context;
    SupervisorFSM* m_fsm;
    ProcessLock* m_lock;

    // 心跳组件
    HeartbeatPolicy* m_heartbeatPolicy;
    HeartbeatTracker* m_heartbeatTracker;
    HeartbeatServer* m_heartbeatServer;

    // IPC组件
    DaemonIpcServer* m_ipcServer;

    // 监控组件
    SystemMonitor* m_systemMonitor;
    ProcessMonitor* m_processMonitor;
    HealthReport* m_healthReport;

    // 注册组件
    ProcessRegistry* m_registry;

    // 日志组件
    DaemonLogger* m_logger;
    AuditLog* m_auditLog;

    bool m_showUi = true;  ///< 是否显示连接状态窗口（--showui / --noui，默认 showui）
    
    // 是否正在关闭所有进程（用于禁用自动重启）
    bool m_shuttingDown;

    // master daemon 内显示连接状态的模型（仅 master 创建）
    ConnectionStatusModel* m_connectionStatusModel;

    // ===== 实时进程日志查看（QML 轮询）=====
    QString m_logProcessName;
    QString m_currentLogFilePath;
    qint64 m_logReadPos = 0;
    QString m_logBuffer;
    /// 上一轮读取末尾未遇换行的字节，需在下次与增量拼接（避免读指针跳过半行导致永远不更新）
    QByteArray m_logByteCarry;
    /// 首次从文件尾向前截取窗口读取时，丢弃到第一个换行为止的半行
    bool m_logWarmupSkipFirstLine = false;
    static constexpr int kMaxLogChars = 200000;

    // 性能监控（仅master daemon使用）
    QMap<QString, ProcessPerformanceMonitor*> m_performanceMonitors;
    QMap<QString, qint64> m_daemonPids;  // daemon-master和daemon-slave的PID
    QMap<QString, qint64> m_childPids;   // 子进程(device/primary/data)的PID，用于性能监控
    /// 各进程是否在启动后已记录过「首包心跳」（仅打一次，避免周期性日志）
    QSet<QString> m_heartbeatFirstLoggedNames;
    QTimer* m_performanceUpdateTimer;
    
    // QML引擎（用于创建连接状态窗口）
    QQmlApplicationEngine* m_qmlEngine;
    AppI18nController* m_appI18n = nullptr;
    SupervisorQmlBridge* m_supervisorQmlBridge = nullptr;
};

#endif // SUPERVISOR_H
