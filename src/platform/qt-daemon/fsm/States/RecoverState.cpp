#include "RecoverState.h"
#include "supervisor/SupervisorContext.h"
#include "config/ProcessConfigDef.h"
#include "recovery/RecoveryPlanner.h"
#include "registry/ProcessRegistry.h"
#include "heartbeat/HeartbeatTracker.h"
#include "fsm/Events.h"
#include "LoggerDll.h"
#include <QTimer>
#include <cstdio>
#include <exception>

RecoverState::RecoverState(SupervisorContext* context, QState* parent)
    : QState(parent)
    , m_context(context)
    , m_recoveryPlanner(nullptr)
{
    setObjectName("RecoverState");
}

bool RecoverState::event(QEvent* event)
{
    try {
        // 检查是否正在关闭
        if (m_context && m_context->isShuttingDown()) {
            fprintf(stderr, "[DAEMON] RecoverState::event shutting down, ignoring recovery events\n");
            fflush(stderr);
            return true; // 消费事件，不处理
        }
        
        if (event && event->type() == static_cast<QEvent::Type>(SupervisorEvent::RecoveryNeeded)) {
            fprintf(stderr, "[DAEMON] RecoverState::event RecoveryNeeded event detected\n");
            fflush(stderr);
            RecoveryNeededEvent* rnEvent = static_cast<RecoveryNeededEvent*>(event);
            if (rnEvent) {
                m_recoveringProcessName = rnEvent->processName;
                fprintf(stderr, "[DAEMON] RecoverState::event processName=%s\n", m_recoveringProcessName.toLocal8Bit().constData());
                fflush(stderr);
                
                // 如果已经进入状态但进程名之前为空，现在执行恢复
                if (m_recoveryPlanner && !m_recoveringProcessName.isEmpty()) {
                    fprintf(stderr, "[DAEMON] RecoverState::event executing recovery for %s\n", m_recoveringProcessName.toLocal8Bit().constData());
                    fflush(stderr);
                    tryPlanRecovery("event(RecoveryNeeded)");
                }
            }
            return true;
        }
        return QState::event(event);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] RecoverState::event exception: %s\n", e.what());
        fflush(stderr);
        return false;
    } catch (...) {
        fprintf(stderr, "[DAEMON] RecoverState::event unknown exception\n");
        fflush(stderr);
        return false;
    }
}

void RecoverState::onEntry(QEvent* event)
{
    try {
        fprintf(stderr, "[DAEMON] RecoverState::onEntry entry\n");
        fflush(stderr);
        
        QState::onEntry(event);
        Logger_WarnM("system", "RecoverState", "Entering RecoverState");

        // 从事件中获取需要恢复的进程（不清空，因为 event() 可能已经设置了）
        if (event) {
            fprintf(stderr, "[DAEMON] RecoverState::onEntry event type=%d, current processName=%s\n", 
                    static_cast<int>(event->type()), m_recoveringProcessName.toLocal8Bit().constData());
            fflush(stderr);
            if (event->type() == static_cast<QEvent::Type>(SupervisorEvent::ProcessExited)) {
                ProcessExitedEvent* peEvent = static_cast<ProcessExitedEvent*>(event);
                m_recoveringProcessName = peEvent->processName;
                fprintf(stderr, "[DAEMON] RecoverState::onEntry ProcessExited, processName=%s\n", m_recoveringProcessName.toLocal8Bit().constData());
                fflush(stderr);
            } else if (event->type() == static_cast<QEvent::Type>(SupervisorEvent::RecoveryNeeded)) {
                RecoveryNeededEvent* rnEvent = static_cast<RecoveryNeededEvent*>(event);
                m_recoveringProcessName = rnEvent->processName;
                fprintf(stderr, "[DAEMON] RecoverState::onEntry RecoveryNeeded, processName=%s\n", m_recoveringProcessName.toLocal8Bit().constData());
                fflush(stderr);
            } else {
                fprintf(stderr, "[DAEMON] RecoverState::onEntry event type mismatch, keeping m_recoveringProcessName=%s\n", m_recoveringProcessName.toLocal8Bit().constData());
                fflush(stderr);
            }
        } else {
            fprintf(stderr, "[DAEMON] RecoverState::onEntry event is null, keeping m_recoveringProcessName=%s\n", m_recoveringProcessName.toLocal8Bit().constData());
            fflush(stderr);
        }

        // 创建恢复规划器（勿 parent 到 QState：状态机可能调整线程亲和性，触发 moveToThread + parent 警告）
        if (!m_recoveryPlanner) {
            m_recoveryPlanner = new RecoveryPlanner(m_context, m_context);
            connect(m_recoveryPlanner, &RecoveryPlanner::recoveryComplete,
                    this, &RecoverState::onRecoveryComplete);
        }

        m_recoveryPlanExecuted = false;

        // 执行恢复策略
        // 如果进程名已设置，立即执行；否则延迟执行，等待 event() 方法设置进程名
        if (!m_recoveringProcessName.isEmpty()) {
            fprintf(stderr, "[DAEMON] RecoverState::onEntry calling planRecovery for %s\n", m_recoveringProcessName.toLocal8Bit().constData());
            fflush(stderr);
            tryPlanRecovery("onEntry(immediate)");
        } else {
            // 延迟执行，等待 RecoveryNeededEvent 通过 event() 方法设置进程名
            fprintf(stderr, "[DAEMON] RecoverState::onEntry no process name yet, deferring recovery (waiting for RecoveryNeededEvent)\n");
            fflush(stderr);
            QTimer::singleShot(100, m_context, [this]() {
                if (m_recoveryPlanExecuted) {
                    fprintf(stderr,
                            "[DAEMON] RecoverState::onEntry deferred timer skipped (recovery already started via event)\n");
                    fflush(stderr);
                    return;
                }
                if (!m_recoveringProcessName.isEmpty()) {
                    fprintf(stderr, "[DAEMON] RecoverState::onEntry deferred recovery, calling planRecovery for %s\n", m_recoveringProcessName.toLocal8Bit().constData());
                    fflush(stderr);
                    tryPlanRecovery("onEntry(deferred-timer)");
                } else {
                    Logger_WarnM("system", "RecoverState", "No process name specified for recovery after delay");
                    fprintf(stderr, "[DAEMON] RecoverState::onEntry still no process name after delay, emitting recoveryFailed\n");
                    fflush(stderr);
                    emit recoveryFailed();
                }
            });
        }
        
        fprintf(stderr, "[DAEMON] RecoverState::onEntry done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] RecoverState::onEntry exception: %s\n", e.what());
        fflush(stderr);
        emit recoveryFailed();
    } catch (...) {
        fprintf(stderr, "[DAEMON] RecoverState::onEntry unknown exception\n");
        fflush(stderr);
        emit recoveryFailed();
    }
}

void RecoverState::onExit(QEvent* event)
{
    m_recoveryPlanExecuted = false;
    QState::onExit(event);
    Logger_InfoM("system", "RecoverState", "Exiting RecoverState");
}

void RecoverState::tryPlanRecovery(const char* reasonTag)
{
    if (m_recoveryPlanExecuted) {
        fprintf(stderr, "[DAEMON] RecoverState::tryPlanRecovery skip duplicate reason=%s process=%s\n",
                reasonTag, m_recoveringProcessName.toLocal8Bit().constData());
        fflush(stderr);
        return;
    }
    if (!m_recoveryPlanner || m_recoveringProcessName.isEmpty())
        return;
    m_recoveryPlanExecuted = true;
    fprintf(stderr, "[DAEMON] RecoverState::tryPlanRecovery reason=%s process=%s\n",
            reasonTag, m_recoveringProcessName.toLocal8Bit().constData());
    fflush(stderr);
    m_recoveryPlanner->planRecovery(m_recoveringProcessName);
}

void RecoverState::onRecoveryComplete(bool success)
{
    try {
        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete entry success=%d processName=%s\n", 
                success ? 1 : 0, m_recoveringProcessName.toLocal8Bit().constData());
        fflush(stderr);
        
        if (success) {
            Logger_InfoM("system", "RecoverState", "Recovery successful for process: %s", qPrintable(m_recoveringProcessName));
            
            // 在发出 recoverySuccess() 之前，重置该进程的心跳统计、重启计数和清除冷却期
            // 这样可以避免转回 ActiveState 时立即触发心跳超时，以及避免冷却期和重启计数阻止后续恢复
            if (!m_recoveringProcessName.isEmpty() && m_context) {
                // 清除冷却期和重置重启计数，允许立即重启
                if (m_recoveryPlanner) {
                    try {
                        m_recoveryPlanner->clearCooldown(m_recoveringProcessName);
                        m_recoveryPlanner->resetRestartCount(m_recoveringProcessName);
                        Logger_DebugM("system", "RecoverState", "Cleared cooldown and reset restart count for %s after successful recovery",
                            qPrintable(m_recoveringProcessName));
                    } catch (const std::exception& e) {
                        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete exception clearing cooldown/resetting restart count: %s\n", e.what());
                        fflush(stderr);
                    } catch (...) {
                        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete unknown exception clearing cooldown/resetting restart count\n");
                        fflush(stderr);
                    }
                }
                
                // 重置心跳统计
                try {
                    ProcessRegistry* registry = m_context->registry();
                    HeartbeatTracker* tracker = m_context->heartbeatTracker();
                    
                    if (tracker && !m_recoveringProcessName.isEmpty()) {
                        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete resetting heartbeat stats for %s\n",
                                m_recoveringProcessName.toLocal8Bit().constData());
                        fflush(stderr);
                        tracker->resetStats(m_recoveringProcessName);
                        Logger_DebugM("system", "RecoverState", "Reset heartbeat stats for %s before recovery success",
                            qPrintable(m_recoveringProcessName));
                    }
                } catch (const std::exception& e) {
                    fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete exception resetting heartbeat stats: %s\n", e.what());
                    fflush(stderr);
                    // 继续执行恢复流程，不因重置统计失败而中断
                } catch (...) {
                    fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete unknown exception resetting heartbeat stats\n");
                    fflush(stderr);
                    // 继续执行恢复流程，不因重置统计失败而中断
                }
            }
            
            // 发出重启请求信号（仅在未关闭时）
            if (!m_recoveringProcessName.isEmpty()) {
                if (m_context && m_context->isShuttingDown()) {
                    fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete shutting down, skipping restart for %s\n", 
                            m_recoveringProcessName.toLocal8Bit().constData());
                    fflush(stderr);
                } else {
                    fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete emitting processRestartRequested for %s\n", 
                            m_recoveringProcessName.toLocal8Bit().constData());
                    fflush(stderr);
                    emit processRestartRequested(m_recoveringProcessName);
                }
            }
            if (!m_context || !m_context->isShuttingDown()) {
                emit recoverySuccess();
            }
        } else {
            Logger_ErrorM("system", "RecoverState", "Recovery failed for process: %s", qPrintable(m_recoveringProcessName));
            emit recoveryFailed();
        }
        
        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete exception: %s\n", e.what());
        fflush(stderr);
        emit recoveryFailed();
    } catch (...) {
        fprintf(stderr, "[DAEMON] RecoverState::onRecoveryComplete unknown exception\n");
        fflush(stderr);
        emit recoveryFailed();
    }
}
