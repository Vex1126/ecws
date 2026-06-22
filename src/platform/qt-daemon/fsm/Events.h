#ifndef FSM_EVENTS_H
#define FSM_EVENTS_H

#include <QEvent>
#include <QString>
#include <QDateTime>
#include <QProcess>

/**
 * @brief FSM事件定义
 * 用于状态机状态转换
 */

// 基础事件类
class SupervisorEvent : public QEvent
{
public:
    enum EventType {
        InitComplete = QEvent::User + 1,
        HeartbeatTimeout,
        HeartbeatReceived,
        ProcessExited,
        ProcessStarted,
        RecoveryNeeded,
        RecoveryComplete,
        StandbyPromoted,
        ConfigChanged,
        ShutdownRequested
    };

    explicit SupervisorEvent(EventType type)
        : QEvent(static_cast<QEvent::Type>(type))
    {}

    virtual ~SupervisorEvent() = default;
};

// 心跳超时事件
class HeartbeatTimeoutEvent : public SupervisorEvent
{
public:
    QString processName;
    QDateTime lastHeartbeat;
    uint32_t missedCount;

    HeartbeatTimeoutEvent(const QString& name, const QDateTime& lastHb, uint32_t missed)
        : SupervisorEvent(HeartbeatTimeout)
        , processName(name)
        , lastHeartbeat(lastHb)
        , missedCount(missed)
    {}
};

// 心跳接收事件
class HeartbeatReceivedEvent : public SupervisorEvent
{
public:
    QString processName;
    QDateTime timestamp;

    HeartbeatReceivedEvent(const QString& name, const QDateTime& ts)
        : SupervisorEvent(HeartbeatReceived)
        , processName(name)
        , timestamp(ts)
    {}
};

// 进程退出事件
class ProcessExitedEvent : public SupervisorEvent
{
public:
    QString processName;
    int exitCode;
    QProcess::ExitStatus exitStatus;

    ProcessExitedEvent(const QString& name, int code, QProcess::ExitStatus status)
        : SupervisorEvent(ProcessExited)
        , processName(name)
        , exitCode(code)
        , exitStatus(status)
    {}
};

// 进程启动事件
class ProcessStartedEvent : public SupervisorEvent
{
public:
    QString processName;
    qint64 pid;

    ProcessStartedEvent(const QString& name, qint64 processId)
        : SupervisorEvent(ProcessStarted)
        , processName(name)
        , pid(processId)
    {}
};

// 恢复需要事件
class RecoveryNeededEvent : public SupervisorEvent
{
public:
    QString processName;

    RecoveryNeededEvent(const QString& name)
        : SupervisorEvent(RecoveryNeeded)
        , processName(name)
    {}
};

// 恢复完成事件
class RecoveryCompleteEvent : public SupervisorEvent
{
public:
    QString processName;
    bool success;

    RecoveryCompleteEvent(const QString& name, bool succeeded)
        : SupervisorEvent(RecoveryComplete)
        , processName(name)
        , success(succeeded)
    {}
};

// 备用提升事件
class StandbyPromotedEvent : public SupervisorEvent
{
public:
    StandbyPromotedEvent()
        : SupervisorEvent(StandbyPromoted)
    {}
};

// 配置变更事件
class ConfigChangedEvent : public SupervisorEvent
{
public:
    ConfigChangedEvent()
        : SupervisorEvent(ConfigChanged)
    {}
};

// 关闭请求事件
class ShutdownRequestedEvent : public SupervisorEvent
{
public:
    ShutdownRequestedEvent()
        : SupervisorEvent(ShutdownRequested)
    {}
};

#endif // FSM_EVENTS_H
