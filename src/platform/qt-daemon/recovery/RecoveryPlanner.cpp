#include "RecoveryPlanner.h"
#include "supervisor/SupervisorContext.h"
#include "CooldownTimer.h"
#include "LoggerDll.h"

RecoveryPlanner::RecoveryPlanner(SupervisorContext* context, QObject* parent)
    : QObject(parent)
    , m_context(context)
    , m_cooldownTimer(new CooldownTimer(this))
{
    connect(m_cooldownTimer, &CooldownTimer::cooldownExpired,
            this, &RecoveryPlanner::onCooldownExpired);
}

RecoveryPlanner::~RecoveryPlanner()
{
}

void RecoveryPlanner::planRecovery(const QString& processName)
{
    Logger_WarnM("system", "RecoveryPlanner", "Planning recovery for process: %s", qPrintable(processName));

    // 检查冷却期
    if (m_cooldownTimer->isInCooldown(processName)) {
        Logger_InfoM("system", "RecoveryPlanner", "Process %s is in cooldown, waiting...", qPrintable(processName));
        return;
    }

    // 决定恢复动作
    RecoveryAction action = decideAction(processName);
    emit actionRequired(action, processName);

    // 执行恢复
    executeRecovery(processName);
}

RecoveryAction RecoveryPlanner::decideAction(const QString& processName)
{
    uint32_t restartCount = getRestartCount(processName);
    uint32_t maxRestarts = m_context->config().recovery().maxRestartAttempts;

    if (restartCount >= maxRestarts) {
        Logger_ErrorM("system", "RecoveryPlanner", "Process %s exceeded max restart attempts: %u",
            qPrintable(processName), static_cast<unsigned>(maxRestarts));
        return RecoveryAction::Escalate;
    }

    if (shouldEscalate(processName)) {
        return RecoveryAction::Escalate;
    }

    return RecoveryAction::Restart;
}

bool RecoveryPlanner::shouldEscalate(const QString& processName)
{
    // 检查是否需要升级处理
    if (!m_context->config().recovery().enableEscalation) {
        return false;
    }

    uint32_t restartCount = getRestartCount(processName);
    // 如果重启次数过多，需要升级处理
    return restartCount >= (m_context->config().recovery().maxRestartAttempts / 2);
}

uint32_t RecoveryPlanner::getRestartCount(const QString& processName) const
{
    return m_restartCounts.value(processName, 0);
}

void RecoveryPlanner::incrementRestartCount(const QString& processName)
{
    m_restartCounts[processName]++;
}

void RecoveryPlanner::onCooldownExpired(const QString& processName)
{
    Logger_InfoM("system", "RecoveryPlanner", "Cooldown expired for %s, can retry recovery", qPrintable(processName));
}

void RecoveryPlanner::resetRestartCount(const QString& processName)
{
    if (m_restartCounts.contains(processName) && m_restartCounts[processName] > 0) {
        Logger_InfoM("system", "RecoveryPlanner", "Resetting restart count for %s from %u to 0",
            qPrintable(processName), static_cast<unsigned>(m_restartCounts[processName]));
        m_restartCounts[processName] = 0;
    }
}

void RecoveryPlanner::clearCooldown(const QString& processName)
{
    m_cooldownTimer->clearCooldown(processName);
    Logger_DebugM("system", "RecoveryPlanner", "Cleared cooldown for %s", qPrintable(processName));
}

void RecoveryPlanner::executeRecovery(const QString& processName)
{
    RecoveryAction action = decideAction(processName);

    switch (action) {
    case RecoveryAction::Restart:
        incrementRestartCount(processName);
        // 启动冷却期
        m_cooldownTimer->startCooldown(processName, m_context->config().recovery().cooldownPeriodMs);
        emit recoveryComplete(true);
        break;

    case RecoveryAction::Escalate:
        Logger_ErrorM("system", "RecoveryPlanner", "Escalating recovery for process: %s", qPrintable(processName));
        emit recoveryComplete(false);
        break;

    case RecoveryAction::Kill:
        Logger_WarnM("system", "RecoveryPlanner", "Killing process: %s", qPrintable(processName));
        emit recoveryComplete(true);
        break;
    }
}
