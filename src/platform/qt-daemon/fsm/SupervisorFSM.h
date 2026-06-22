#ifndef SUPERVISOR_FSM_H
#define SUPERVISOR_FSM_H

#include <QObject>
#include <QStateMachine>
#include <QState>
#include "supervisor/SupervisorContext.h"

class SupervisorContext;
class SupervisorEvent;
class InitState;
class ActiveState;
class SuspectState;
class RecoverState;
class StandbyState;

/**
 * @brief 守护进程状态机
 * 控制守护进程的状态转换和业务逻辑
 */
class SupervisorFSM : public QObject
{
    Q_OBJECT

public:
    explicit SupervisorFSM(SupervisorContext* context, QObject* parent = nullptr);
    ~SupervisorFSM();

    // 启动状态机
    bool start();

    // 停止状态机
    void stop();

    // 发送事件
    void postEvent(SupervisorEvent* event);

    // 获取当前状态名称
    QString currentStateName() const;

    // 状态访问器
    InitState* initState() const { return m_initState; }
    ActiveState* activeState() const { return m_activeState; }
    SuspectState* suspectState() const { return m_suspectState; }
    RecoverState* recoverState() const { return m_recoverState; }
    StandbyState* standbyState() const { return m_standbyState; }

signals:
    void stateChanged(const QString& stateName);
    void processStartRequested(const QString& processName);
    void processStopRequested(const QString& processName);
    void processRestartRequested(const QString& processName);

protected:
    bool event(QEvent* event) override;

private:
    void setupTransitions();
    void setupStateConnections();

    SupervisorContext* m_context;
    QStateMachine* m_stateMachine;

    // 状态对象
    InitState* m_initState;
    ActiveState* m_activeState;
    SuspectState* m_suspectState;
    RecoverState* m_recoverState;
    StandbyState* m_standbyState;
};

#endif // SUPERVISOR_FSM_H
