#include "CooldownTimer.h"
#include "LoggerDll.h"

CooldownTimer::CooldownTimer(QObject* parent)
    : QObject(parent)
    , m_defaultCooldownMs(5000)
{
}

bool CooldownTimer::isInCooldown(const QString& processName) const
{
    if (!m_cooldowns.contains(processName)) {
        return false;
    }

    const CooldownInfo& info = m_cooldowns.value(processName);
    QDateTime now = QDateTime::currentDateTime();
    qint64 elapsedMs = info.startTime.msecsTo(now);

    return elapsedMs < static_cast<qint64>(info.durationMs);
}

void CooldownTimer::startCooldown(const QString& processName, uint32_t durationMs)
{
    if (durationMs == 0) {
        durationMs = m_defaultCooldownMs;
    }

    // 如果已有冷却期，先清除
    if (m_cooldowns.contains(processName)) {
        CooldownInfo& oldInfo = m_cooldowns[processName];
        if (oldInfo.timer) {
            oldInfo.timer->stop();
            oldInfo.timer->deleteLater();
        }
    }

    CooldownInfo info;
    info.startTime = QDateTime::currentDateTime();
    info.durationMs = durationMs;
    info.timer = new QTimer(this);
    info.timer->setSingleShot(true);
    info.timer->setInterval(static_cast<int>(durationMs));

    connect(info.timer, &QTimer::timeout, this, [this, processName]() {
        emit cooldownExpired(processName);
        if (m_cooldowns.contains(processName)) {
            m_cooldowns.remove(processName);
        }
    });

    m_cooldowns[processName] = info;
    info.timer->start();

    Logger_DebugM("system", "CooldownTimer", "Started cooldown for %s duration: %u ms",
        qPrintable(processName), static_cast<unsigned>(durationMs));
}

void CooldownTimer::clearCooldown(const QString& processName)
{
    if (m_cooldowns.contains(processName)) {
        CooldownInfo& info = m_cooldowns[processName];
        if (info.timer) {
            info.timer->stop();
            info.timer->deleteLater();
        }
        m_cooldowns.remove(processName);
        Logger_DebugM("system", "CooldownTimer", "Cleared cooldown for %s", qPrintable(processName));
    }
}

void CooldownTimer::onCooldownExpired()
{
    // 由lambda处理
}
