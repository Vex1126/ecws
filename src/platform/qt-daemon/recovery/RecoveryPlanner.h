#ifndef RECOVERY_PLANNER_H
#define RECOVERY_PLANNER_H

#include <QObject>
#include <QString>
#include <QMap>
#include "RecoveryAction.h"
#include "supervisor/SupervisorContext.h"

class SupervisorContext;
class CooldownTimer;

/**
 * @brief 恢复规划器
 * 决策：是否重启、升级处理
 */
class RecoveryPlanner : public QObject
{
    Q_OBJECT

public:
    explicit RecoveryPlanner(SupervisorContext* context, QObject* parent = nullptr);
    ~RecoveryPlanner();

    // 规划恢复策略
    void planRecovery(const QString& processName);
    
    // 重置重启计数（当进程恢复正常时调用）
    void resetRestartCount(const QString& processName);
    
    // 清除冷却期（当进程成功恢复时调用）
    void clearCooldown(const QString& processName);

signals:
    void recoveryComplete(bool success);
    void actionRequired(RecoveryAction action, const QString& processName);

private slots:
    void onCooldownExpired(const QString& processName);
    void executeRecovery(const QString& processName);

private:
    RecoveryAction decideAction(const QString& processName);
    bool shouldEscalate(const QString& processName);
    uint32_t getRestartCount(const QString& processName) const;
    void incrementRestartCount(const QString& processName);

    SupervisorContext* m_context;
    CooldownTimer* m_cooldownTimer;
    QMap<QString, uint32_t> m_restartCounts;
};

#endif // RECOVERY_PLANNER_H
