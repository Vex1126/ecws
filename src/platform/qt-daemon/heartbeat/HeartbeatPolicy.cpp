#include "HeartbeatPolicy.h"

HeartbeatPolicy::HeartbeatPolicy(const SupervisorConfig::HeartbeatConfig& config)
    : m_intervalMs(config.intervalMs)
    , m_timeoutMs(config.timeoutMs)
    , m_maxMissedCount(config.maxMissedCount)
    , m_suspectThresholdMs(config.suspectThresholdMs)
{
}

bool HeartbeatPolicy::isTimeout(uint64_t lastHeartbeatMs, uint64_t currentMs) const
{
    if (lastHeartbeatMs == 0) {
        return false; // 从未收到心跳，不算超时
    }
    return (currentMs - lastHeartbeatMs) > m_timeoutMs;
}

bool HeartbeatPolicy::shouldEnterSuspect(uint32_t missedCount) const
{
    return missedCount >= 1; // 丢失一次心跳就进入Suspect
}

bool HeartbeatPolicy::shouldRecover(uint32_t missedCount) const
{
    return missedCount >= m_maxMissedCount;
}
