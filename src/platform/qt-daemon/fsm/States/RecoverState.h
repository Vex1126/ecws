#ifndef RECOVER_STATE_H
#define RECOVER_STATE_H

#include <QState>
#include "supervisor/SupervisorContext.h"

class SupervisorContext;
class RecoveryPlanner;

/**
 * @brief 执行重启/恢复状态
 * 执行故障恢复策略
 */
class RecoverState : public QState
{
    Q_OBJECT

public:
    explicit RecoverState(SupervisorContext* context, QState* parent = nullptr);

signals:
    void recoverySuccess();
    void recoveryFailed();
    void processRestartRequested(const QString& processName);

protected:
    void onEntry(QEvent* event) override;
    void onExit(QEvent* event) override;
    bool event(QEvent* event) override;

private slots:
    void onRecoveryComplete(bool success);

private:
    void tryPlanRecovery(const char* reasonTag);

    SupervisorContext* m_context;
    RecoveryPlanner* m_recoveryPlanner;
    QString m_recoveringProcessName;
    /// 防止 onEntry 的 singleShot 与 event(RecoveryNeeded) 各调一次 planRecovery → 双重 restart
    bool m_recoveryPlanExecuted = false;
};

#endif // RECOVER_STATE_H
