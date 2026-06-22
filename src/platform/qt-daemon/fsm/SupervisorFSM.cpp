#include "SupervisorFSM.h"
#include "States/InitState.h"
#include "States/ActiveState.h"
#include "States/SuspectState.h"
#include "States/RecoverState.h"
#include "States/StandbyState.h"
#include "Events.h"
#include "heartbeat/HeartbeatTracker.h"
#include <QCoreApplication>
#include "LoggerDll.h"
#include <cstdio>
#include <exception>

SupervisorFSM::SupervisorFSM(SupervisorContext* context, QObject* parent)
    : QObject(parent)
    , m_context(context)
    , m_stateMachine(new QStateMachine(this))
    , m_initState(nullptr)
    , m_activeState(nullptr)
    , m_suspectState(nullptr)
    , m_recoverState(nullptr)
    , m_standbyState(nullptr)
{
    // 创建状态对象
    m_initState = new InitState(m_context, m_stateMachine);
    m_activeState = new ActiveState(m_context, m_stateMachine);
    m_suspectState = new SuspectState(m_context, m_stateMachine);
    m_recoverState = new RecoverState(m_context, m_stateMachine);
    m_standbyState = new StandbyState(m_context, m_stateMachine);

    // 设置初始状态
    m_stateMachine->setInitialState(m_initState);

    // 设置状态转换
    setupTransitions();

    // 设置状态连接
    setupStateConnections();

    // 监听每个状态的entered信号来跟踪状态变化
    connect(m_initState, &QState::entered, this, [this]() {
        emit stateChanged(m_initState->objectName());
    });
    connect(m_activeState, &QState::entered, this, [this]() {
        emit stateChanged(m_activeState->objectName());
    });
    connect(m_suspectState, &QState::entered, this, [this]() {
        emit stateChanged(m_suspectState->objectName());
    });
    connect(m_recoverState, &QState::entered, this, [this]() {
        emit stateChanged(m_recoverState->objectName());
    });
    connect(m_standbyState, &QState::entered, this, [this]() {
        emit stateChanged(m_standbyState->objectName());
    });
}

SupervisorFSM::~SupervisorFSM()
{
    stop();
}

bool SupervisorFSM::start()
{
    if (m_stateMachine->isRunning()) {
        return true;
    }

    m_stateMachine->start();
    Logger_InfoM("system", "SupervisorFSM", "Supervisor FSM started");
    return true;
}

void SupervisorFSM::stop()
{
    if (m_stateMachine->isRunning()) {
        m_stateMachine->stop();
        Logger_InfoM("system", "SupervisorFSM", "Supervisor FSM stopped");
    }
}

void SupervisorFSM::postEvent(SupervisorEvent* event)
{
    try {
        const bool silentHb
            = event
           && event->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatReceived);
        if (!silentHb) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::postEvent entry\n");
            fflush(stderr);
        }
        if (!event) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::postEvent event is null!\n");
            fflush(stderr);
            return;
        }
        if (!silentHb) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::postEvent before QCoreApplication::postEvent\n");
            fflush(stderr);
        }
        QCoreApplication::postEvent(this, event);
        if (!silentHb) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::postEvent after QCoreApplication::postEvent\n");
            fflush(stderr);
        }
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] SupervisorFSM::postEvent exception: %s\n", e.what());
        fflush(stderr);
    } catch (...) {
        fprintf(stderr, "[DAEMON] SupervisorFSM::postEvent unknown exception\n");
        fflush(stderr);
    }
}

QString SupervisorFSM::currentStateName() const
{
    try {
        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName entry\n");
        fflush(stderr);
        
        if (!m_stateMachine) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName m_stateMachine is null!\n");
            fflush(stderr);
            return "Unknown";
        }
        
        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName checking isRunning\n");
        fflush(stderr);
        bool isRunning = false;
        try {
            isRunning = m_stateMachine->isRunning();
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName isRunning=%d\n", isRunning ? 1 : 0);
            fflush(stderr);
        } catch (...) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName exception checking isRunning\n");
            fflush(stderr);
            return "Unknown";
        }
        
        if (!isRunning) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName state machine is not running\n");
            fflush(stderr);
            return "Unknown";
        }
        
        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName before configuration()\n");
        fflush(stderr);
        QSet<QAbstractState*> config;
        try {
            config = m_stateMachine->configuration();
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName configuration() returned, size=%d\n", config.size());
            fflush(stderr);
        } catch (const std::exception& e) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName exception calling configuration(): %s\n", e.what());
            fflush(stderr);
            return "Unknown";
        } catch (...) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName unknown exception calling configuration()\n");
            fflush(stderr);
            return "Unknown";
        }
        
        if (config.size() > 0) {
            fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName iterating configuration\n");
            fflush(stderr);
            try {
                auto it = config.begin();
                if (it != config.end()) {
                    QAbstractState* state = *it;
                    if (state) {
                        QString name = state->objectName();
                        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName returning: %s\n", name.toLocal8Bit().constData());
                        fflush(stderr);
                        return name;
                    }
                }
            } catch (const std::exception& e) {
                fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName exception iterating configuration: %s\n", e.what());
                fflush(stderr);
                return "Unknown";
            } catch (...) {
                fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName unknown exception iterating configuration\n");
                fflush(stderr);
                return "Unknown";
            }
        }
        
        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName returning Unknown\n");
        fflush(stderr);
        return "Unknown";
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName exception: %s\n", e.what());
        fflush(stderr);
        return "Unknown";
    } catch (...) {
        fprintf(stderr, "[DAEMON] SupervisorFSM::currentStateName unknown exception\n");
        fflush(stderr);
        return "Unknown";
    }
}

bool SupervisorFSM::event(QEvent* event)
{
    try {
        if (event->type() >= QEvent::User) {
            if (!m_stateMachine) {
                fprintf(stderr, "[DAEMON] SupervisorFSM::event m_stateMachine is null!\n");
                fflush(stderr);
                return false;
            }
            if (!m_stateMachine->isRunning()) {
                fprintf(stderr, "[DAEMON] SupervisorFSM::event m_stateMachine is not running!\n");
                fflush(stderr);
                return false;
            }
            SupervisorEvent* sev = static_cast<SupervisorEvent*>(event);

            // 周期性心跳：静默路由，不打日志
            if (sev->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatReceived)) {
                QSet<QAbstractState*> config = m_stateMachine->configuration();
                if (!config.isEmpty()) {
                    QAbstractState* activeState = *config.begin();
                    if (activeState) {
                        HeartbeatReceivedEvent* hbEvent = static_cast<HeartbeatReceivedEvent*>(sev);
                        auto* newEvent = new HeartbeatReceivedEvent(hbEvent->processName, hbEvent->timestamp);
                        QCoreApplication::postEvent(activeState, newEvent);
                        return true;
                    }
                }
                return false;
            }

            fprintf(stderr, "[DAEMON] SupervisorFSM::event received custom event type=%d\n", static_cast<int>(event->type()));
            fflush(stderr);

            if (sev->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatTimeout)) {
                QSet<QAbstractState*> config = m_stateMachine->configuration();
                if (!config.isEmpty()) {
                    QAbstractState* activeState = *config.begin();
                    if (activeState) {
                        HeartbeatTimeoutEvent* hbEvent = static_cast<HeartbeatTimeoutEvent*>(sev);
                        HeartbeatTimeoutEvent* newEvent = new HeartbeatTimeoutEvent(
                            hbEvent->processName,
                            hbEvent->lastHeartbeat,
                            hbEvent->missedCount);
                        QCoreApplication::postEvent(activeState, newEvent);
                        return true;
                    }
                }
            }
            
            if (sev->type() == static_cast<QEvent::Type>(SupervisorEvent::ProcessExited)) {
                fprintf(stderr, "[DAEMON] SupervisorFSM::event ProcessExited, routing to active state\n");
                fflush(stderr);
                QSet<QAbstractState*> config = m_stateMachine->configuration();
                if (!config.isEmpty()) {
                    QAbstractState* activeState = *config.begin();
                    if (activeState) {
                        fprintf(stderr, "[DAEMON] SupervisorFSM::event active state: %s\n", activeState->objectName().toLocal8Bit().constData());
                        fflush(stderr);
                        // 创建一个新的事件副本，因为 postEvent 会取得所有权
                        ProcessExitedEvent* peEvent = static_cast<ProcessExitedEvent*>(sev);
                        if (!peEvent) {
                            fprintf(stderr, "[DAEMON] SupervisorFSM::event ProcessExited event is null!\n");
                            fflush(stderr);
                            return false;
                        }
                        // 验证进程名有效性
                        if (peEvent->processName.isEmpty()) {
                            fprintf(stderr, "[DAEMON] SupervisorFSM::event ProcessExited event has empty processName!\n");
                            fflush(stderr);
                            return false;
                        }
                        ProcessExitedEvent* newEvent = new ProcessExitedEvent(
                            peEvent->processName,
                            peEvent->exitCode,
                            peEvent->exitStatus
                        );
                        fprintf(stderr, "[DAEMON] SupervisorFSM::event before QCoreApplication::postEvent to state\n");
                        fflush(stderr);
                        try {
                            QCoreApplication::postEvent(activeState, newEvent);
                            fprintf(stderr, "[DAEMON] SupervisorFSM::event after QCoreApplication::postEvent to state\n");
                            fflush(stderr);
                        } catch (...) {
                            fprintf(stderr, "[DAEMON] SupervisorFSM::event exception in QCoreApplication::postEvent\n");
                            fflush(stderr);
                            delete newEvent; // 清理事件
                            return false;
                        }
                        return true;
                    }
                }
            }
            
            fprintf(stderr, "[DAEMON] SupervisorFSM::event before m_stateMachine->postEvent\n");
            fflush(stderr);
            // 将事件传递给状态机
            m_stateMachine->postEvent(sev);
            fprintf(stderr, "[DAEMON] SupervisorFSM::event after m_stateMachine->postEvent\n");
            fflush(stderr);
            return true;
        }
        return QObject::event(event);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] SupervisorFSM::event exception: %s\n", e.what());
        fflush(stderr);
        return false;
    } catch (...) {
        fprintf(stderr, "[DAEMON] SupervisorFSM::event unknown exception\n");
        fflush(stderr);
        return false;
    }
}

void SupervisorFSM::setupTransitions()
{
    // Init -> Active (初始化完成)
    m_initState->addTransition(m_initState, &InitState::initialized, m_activeState);

    // Active -> Suspect (心跳超时)
    m_activeState->addTransition(m_activeState, &ActiveState::heartbeatTimeout, m_suspectState);

    // Suspect -> Active (心跳恢复)
    m_suspectState->addTransition(m_suspectState, &SuspectState::heartbeatRecovered, m_activeState);

    // Suspect -> Recover (需要恢复)
    m_suspectState->addTransition(m_suspectState, &SuspectState::recoveryNeeded, m_recoverState);

    // Recover -> Active (恢复成功)
    m_recoverState->addTransition(m_recoverState, &RecoverState::recoverySuccess, m_activeState);

    // Recover -> Suspect (恢复失败，继续观察)
    m_recoverState->addTransition(m_recoverState, &RecoverState::recoveryFailed, m_suspectState);

    // Standby -> Active (备用提升为主)
    m_standbyState->addTransition(m_standbyState, &StandbyState::promoted, m_activeState);
}

void SupervisorFSM::setupStateConnections()
{
    // 连接状态信号到FSM信号
    connect(m_activeState, &ActiveState::processStartRequested,
            this, &SupervisorFSM::processStartRequested);
    connect(m_activeState, &ActiveState::processStopRequested,
            this, &SupervisorFSM::processStopRequested);
    connect(m_activeState, &ActiveState::processRestartRequested,
            this, &SupervisorFSM::processRestartRequested);

    connect(m_suspectState, &SuspectState::processRestartRequested,
            this, &SupervisorFSM::processRestartRequested);
    
    // 当 ActiveState 发出 heartbeatTimeout 信号时，发送 HeartbeatTimeoutEvent 事件到 SuspectState
    // 这样 SuspectState::onEntry 就能收到正确的事件并获取 processType
    connect(m_activeState, &ActiveState::heartbeatTimeout, this, [this](const QString& processName) {
        if (m_context && m_context->heartbeatTracker()) {
            HeartbeatTimeoutEvent* event = new HeartbeatTimeoutEvent(
                processName,
                m_context->heartbeatTracker()->lastHeartbeatTime(processName),
                m_context->heartbeatTracker()->getMissedCount(processName)
            );
            QCoreApplication::postEvent(m_suspectState, event);
        } else {
            HeartbeatTimeoutEvent* event = new HeartbeatTimeoutEvent(
                processName,
                QDateTime(),
                0
            );
            QCoreApplication::postEvent(m_suspectState, event);
        }
    });
    
    // 当 SuspectState 发出 recoveryNeeded 信号时，发送 RecoveryNeededEvent 事件到 RecoverState
    connect(m_suspectState, &SuspectState::recoveryNeeded, this, [this](const QString& processName) {
        RecoveryNeededEvent* event = new RecoveryNeededEvent(processName);
        QCoreApplication::postEvent(m_recoverState, event);
    });

    connect(m_recoverState, &RecoverState::processRestartRequested,
            this, &SupervisorFSM::processRestartRequested);
}
