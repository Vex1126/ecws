#include "ActiveState.h"
#include "supervisor/SupervisorContext.h"
#include "registry/ProcessRegistry.h"
#include "recovery/RecoveryPlanner.h"
#include "fsm/Events.h"
#include "config/ProcessConfigDef.h"
#include "config/ProcessConfigMapping.h"
#include <QTimer>
#include "LoggerDll.h"
#include <algorithm>
#include <cstdio>
#include <exception>

ActiveState::ActiveState(SupervisorContext* context, QState* parent)
    : QState(parent)
    , m_context(context)
{
    setObjectName("ActiveState");
}

bool ActiveState::event(QEvent* event)
{
    try {
        if (event->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatReceived)) {
            auto* hbEvent = static_cast<HeartbeatReceivedEvent*>(event);
            onHeartbeatReceived(hbEvent->processName);
            return true;
        }
        fprintf(stderr, "[DAEMON] ActiveState::event entry type=%d\n", static_cast<int>(event->type()));
        fflush(stderr);
        if (event->type() == static_cast<QEvent::Type>(SupervisorEvent::ProcessExited)) {
            fprintf(stderr, "[DAEMON] ActiveState::event ProcessExited\n");
            fflush(stderr);
            ProcessExitedEvent* peEvent = static_cast<ProcessExitedEvent*>(event);
            if (peEvent) {
                fprintf(stderr, "[DAEMON] ActiveState::event processName=%s exitCode=%d\n", 
                        peEvent->processName.toLocal8Bit().constData(), peEvent->exitCode);
                fflush(stderr);
                onProcessExited(peEvent->processName, peEvent->exitCode, peEvent->exitStatus);
            } else {
                fprintf(stderr, "[DAEMON] ActiveState::event ProcessExited event is null!\n");
                fflush(stderr);
            }
            return true;
        }
        if (event->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatTimeout)) {
            fprintf(stderr, "[DAEMON] ActiveState::event HeartbeatTimeout\n");
            fflush(stderr);
            HeartbeatTimeoutEvent* hbEvent = static_cast<HeartbeatTimeoutEvent*>(event);
            if (hbEvent) {
                onHeartbeatTimeout(hbEvent->processName);
            } else {
                fprintf(stderr, "[DAEMON] ActiveState::event HeartbeatTimeout event is null!\n");
                fflush(stderr);
            }
            return true;
        }
        fprintf(stderr, "[DAEMON] ActiveState::event calling QState::event type=%d\n", static_cast<int>(event->type()));
        fflush(stderr);
        bool result = QState::event(event);
        fprintf(stderr, "[DAEMON] ActiveState::event QState::event returned %d\n", result ? 1 : 0);
        fflush(stderr);
        return result;
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] ActiveState::event exception: %s\n", e.what());
        fflush(stderr);
        return false;
    } catch (...) {
        fprintf(stderr, "[DAEMON] ActiveState::event unknown exception\n");
        fflush(stderr);
        return false;
    }
}

void ActiveState::onEntry(QEvent* event)
{
    QState::onEntry(event);
    Logger_InfoM("system", "ActiveState", "Entering ActiveState - Normal supervision mode");

    // 按 startupOrder 排序后启动：daemon-master 为本进程跳过；daemon-slave 走 startSlaveDaemon；其余为 --child 业务进程
    // 业务进程仅在未注册时启动，避免从 RecoverState 转回时重复启动；slave 是否在运行由 Supervisor 侧判断
    if (m_context && m_context->isMasterDaemon()) {
        auto* registry = m_context->registry();
        if (!registry) {
            Logger_WarnM("system", "ActiveState", "ProcessRegistry not available");
            return;
        }

        QList<ProcessConfigDef> ordered = m_context->processConfigs();
        std::sort(ordered.begin(), ordered.end(), [](const ProcessConfigDef& a, const ProcessConfigDef& b) {
            if (a.startupOrder != b.startupOrder)
                return a.startupOrder < b.startupOrder;
            return a.name < b.name;
        });

        for (const ProcessConfigDef& pc : ordered) {
            if (!pc.enabled)
                continue;
            if (isDaemonSelfMasterConfig(pc))
                continue;

            const int delayMs = pc.startupDelayMs;
            const QString processName = pc.name;
            /* 使用 m_context 而非 QState(this)：对 QState 挂 singleShot 可能触发 Qt 对状态做 moveToThread，与“有 parent 不可移动”冲突 */
            QTimer::singleShot(delayMs, m_context, [this, registry, processName, pc]() {
                if (isDaemonSelfSlaveConfig(pc)) {
                    Logger_InfoM("system", "ActiveState", "Request start daemon slave (scheduled)");
                    emit processStartRequested(processName);
                    return;
                }
                if (!registry->isRegistered(processName)) {
                    Logger_InfoM("system", "ActiveState", "Starting %s", qPrintable(processName));
                    emit processStartRequested(processName);
                } else {
                    Logger_DebugM("system", "ActiveState", "%s already registered, skipping start", qPrintable(processName));
                }
            });
        }
    }
}

void ActiveState::onExit(QEvent* event)
{
    QState::onExit(event);
    Logger_InfoM("system", "ActiveState", "Exiting ActiveState");
}

void ActiveState::onHeartbeatReceived(const QString& processName)
{
    try {
        if (m_context) {
            try {
                ProcessRegistry* registry = m_context->registry();
                if (registry) {
                    ProcessRegistry::ProcessEntry entry = registry->getProcess(processName);
                    if (!entry.name.isEmpty()) {
                        static QMap<QString, QDateTime> lastResetTime;
                        QDateTime now = QDateTime::currentDateTime();
                        QDateTime lastReset = lastResetTime.value(entry.name);

                        if (!lastReset.isValid() || lastReset.msecsTo(now) > 60000) {
                            RecoveryPlanner* planner = new RecoveryPlanner(m_context, this);
                            planner->resetRestartCount(entry.name);
                            planner->clearCooldown(entry.name);
                            planner->deleteLater();
                            lastResetTime[entry.name] = now;
                        }
                    }
                }
            } catch (const std::exception& e) {
                Logger_WarnM("system", "ActiveState", "onHeartbeatReceived reset restart count failed: %s", e.what());
            } catch (...) {
                Logger_WarnM("system", "ActiveState", "onHeartbeatReceived reset restart count unknown exception");
            }
        }
    } catch (const std::exception& e) {
        Logger_WarnM("system", "ActiveState", "onHeartbeatReceived exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "ActiveState", "onHeartbeatReceived unknown exception");
    }
}

void ActiveState::onHeartbeatTimeout(const QString& processName)
{
    try {
        if (!m_context) {
            Logger_WarnM("system", "ActiveState", "onHeartbeatTimeout: context is null");
            return;
        }

        if (m_context->isShuttingDown()) {
            return;
        }

        Logger_WarnM("system", "ActiveState", "Heartbeat timeout for process: %s", qPrintable(processName));
        emit heartbeatTimeout(processName);
    } catch (const std::exception& e) {
        Logger_WarnM("system", "ActiveState", "onHeartbeatTimeout exception: %s", e.what());
    } catch (...) {
        Logger_WarnM("system", "ActiveState", "onHeartbeatTimeout unknown exception");
    }
}

void ActiveState::onProcessExited(const QString& processName, int exitCode, QProcess::ExitStatus exitStatus)
{
    try {
        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited entry name=%s exitCode=%d\n", 
                processName.toLocal8Bit().constData(), exitCode);
        fflush(stderr);
        
        // 验证进程名有效性
        if (processName.isEmpty()) {
            fprintf(stderr, "[DAEMON] ActiveState::onProcessExited processName is empty!\n");
            fflush(stderr);
            return;
        }
        
        if (!m_context) {
            fprintf(stderr, "[DAEMON] ActiveState::onProcessExited m_context is null!\n");
            fflush(stderr);
            return;
        }
        
        Logger_WarnM("system", "ActiveState", "Process exited: %s exit code: %d", qPrintable(processName), exitCode);
        
        // 检查是否正在关闭所有进程（通过SupervisorContext的shuttingDown标志）
        if (m_context && m_context->isShuttingDown()) {
            fprintf(stderr, "[DAEMON] ActiveState::onProcessExited shutting down, skipping restart for %s\n", 
                    processName.toLocal8Bit().constData());
            fflush(stderr);
            return;
        }
        
        // 根据配置决定是否自动重启
        bool autoRestart = false;
        try {
            if (m_context) {
                autoRestart = m_context->config().processStart().autoRestart;
                fprintf(stderr, "[DAEMON] ActiveState::onProcessExited autoRestart=%d\n", autoRestart ? 1 : 0);
                fflush(stderr);
            } else {
                fprintf(stderr, "[DAEMON] ActiveState::onProcessExited m_context is null in config access\n");
                fflush(stderr);
                autoRestart = true; // 默认重启
            }
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] ActiveState::onProcessExited exception getting config: %s\n", e.what());
            fflush(stderr);
            autoRestart = true; // 默认重启
        } catch (...) {
            fprintf(stderr, "[DAEMON] ActiveState::onProcessExited unknown exception getting config\n");
            fflush(stderr);
            autoRestart = true; // 默认重启
        }
        
        if (autoRestart) {
            // Crash-loop circuit breaker: if a process keeps crashing rapidly, pause restart.
            const bool isCrash = (exitStatus == QProcess::CrashExit);
            if (isCrash) {
                constexpr qint64 kCrashWindowMs = 20000;
                constexpr int kCrashThreshold = 5;
                const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
                const qint64 windowStart = m_crashBurstStartMs.value(processName, 0);

                if (windowStart == 0 || (nowMs - windowStart) > kCrashWindowMs) {
                    m_crashBurstStartMs[processName] = nowMs;
                    m_crashBurstCount[processName] = 1;
                } else {
                    m_crashBurstCount[processName] = m_crashBurstCount.value(processName, 0) + 1;
                }

                const int burst = m_crashBurstCount.value(processName, 0);
                if (burst >= kCrashThreshold) {
                    Logger_ErrorM("system", "ActiveState",
                                  "Process %s crash-loop detected (%d crashes in %lldms), pause auto-restart",
                                  qPrintable(processName), burst, static_cast<long long>(kCrashWindowMs));
                    fprintf(stderr,
                            "[DAEMON] ActiveState::onProcessExited crash-loop for %s (%d crashes/%lldms), skip restart\n",
                            processName.toLocal8Bit().constData(), burst, static_cast<long long>(kCrashWindowMs));
                    fflush(stderr);
                    return;
                }
            } else {
                m_crashBurstCount.remove(processName);
                m_crashBurstStartMs.remove(processName);
            }

            Logger_InfoM("system", "ActiveState", "Requesting restart for process: %s", qPrintable(processName));
            fprintf(stderr, "[DAEMON] ActiveState::onProcessExited before emit processRestartRequested\n");
            fflush(stderr);
            try {
                // 使用 QTimer::singleShot 延迟发送信号，避免在事件处理中直接emit导致崩溃
                QTimer::singleShot(0, m_context, [this, processName]() {
                    try {
                        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited timer callback, emitting processRestartRequested for %s\n", 
                                processName.toLocal8Bit().constData());
                        fflush(stderr);
                        emit processRestartRequested(processName);
                        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited timer callback, emit done\n");
                        fflush(stderr);
                    } catch (const std::exception& e) {
                        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited timer callback exception: %s\n", e.what());
                        fflush(stderr);
                    } catch (...) {
                        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited timer callback unknown exception\n");
                        fflush(stderr);
                    }
                });
                fprintf(stderr, "[DAEMON] ActiveState::onProcessExited after scheduling timer\n");
                fflush(stderr);
            } catch (const std::exception& e) {
                fprintf(stderr, "[DAEMON] ActiveState::onProcessExited exception scheduling timer: %s\n", e.what());
                fflush(stderr);
            } catch (...) {
                fprintf(stderr, "[DAEMON] ActiveState::onProcessExited unknown exception scheduling timer\n");
                fflush(stderr);
            }
        } else {
            Logger_InfoM("system", "ActiveState", "Auto-restart disabled, not restarting process: %s", qPrintable(processName));
        }
        
        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited exception: %s\n", e.what());
        fflush(stderr);
    } catch (...) {
        fprintf(stderr, "[DAEMON] ActiveState::onProcessExited unknown exception\n");
        fflush(stderr);
    }
}
