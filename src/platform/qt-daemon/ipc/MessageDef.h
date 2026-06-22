#ifndef MESSAGE_DEF_H
#define MESSAGE_DEF_H

#include <QJsonObject>
#include <QMetaType>
#include <QString>

/**
 * @brief IPC 中表示「守护进程侧」的固定逻辑名（非配置文件中的进程名）
 */
inline QString ipcDaemonProcessName()
{
    return QStringLiteral("daemon");
}

/**
 * @brief IPC 服务器名称
 */
struct IPCServerNames {
    static const char* Daemon;
};

/**
 * @brief 消息类型枚举
 */
enum class MessageType {
    Unknown = 0,
    Heartbeat,
    ProcessControl,
    ControlCommand,
    StatusReport,
    /// 主守护进程发往子进程：控制业务窗口显隐
    UiVisibility = 5
};

/**
 * @brief 进程控制命令
 */
enum class ProcessControlCommand {
    Start = 0,
    Stop = 1,
    Restart = 2,
    Status = 3
};

/**
 * @brief IPC 消息结构（收发均以进程名为键，不再使用枚举 ProcessType）
 */
struct IPCMessage {
    QString fromProcessName;
    QString toProcessName;
    MessageType messageType = MessageType::Unknown;
    QJsonObject payload;
};

Q_DECLARE_METATYPE(MessageType)
Q_DECLARE_METATYPE(ProcessControlCommand)
Q_DECLARE_METATYPE(IPCMessage)

#endif // MESSAGE_DEF_H
