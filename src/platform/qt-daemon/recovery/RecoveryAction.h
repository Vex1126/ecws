#ifndef RECOVERY_ACTION_H
#define RECOVERY_ACTION_H

#include <QString>

/**
 * @brief 恢复动作类型
 */
enum class RecoveryAction {
    Restart,      // 重启进程
    Kill,         // 强制杀死进程
    Escalate      // 升级处理（记录日志、通知等）
};

/**
 * @brief 恢复动作结果
 */
struct RecoveryResult {
    bool success;
    QString message;
    RecoveryAction action;

    RecoveryResult(bool s = false, const QString& msg = "", RecoveryAction act = RecoveryAction::Restart)
        : success(s), message(msg), action(act)
    {}
};

#endif // RECOVERY_ACTION_H
