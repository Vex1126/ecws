#ifndef HEARTBEAT_POLICY_H
#define HEARTBEAT_POLICY_H

#include <cstdint>
#include "supervisor/SupervisorConfig.h"

/**
 * @brief 心跳策略配置
 * 超时阈值、容忍次数等
 */
class HeartbeatPolicy
{
public:
    explicit HeartbeatPolicy(const SupervisorConfig::HeartbeatConfig& config);

    // 判断是否超时
    bool isTimeout(uint64_t lastHeartbeatMs, uint64_t currentMs) const;

    // 判断是否进入Suspect状态
    bool shouldEnterSuspect(uint32_t missedCount) const;

    // 判断是否需要恢复
    bool shouldRecover(uint32_t missedCount) const;

    // 获取心跳间隔
    uint32_t intervalMs() const { return m_intervalMs; }

    // 获取超时阈值
    uint32_t timeoutMs() const { return m_timeoutMs; }

    // 获取最大容忍次数
    uint32_t maxMissedCount() const { return m_maxMissedCount; }

    // 获取Suspect阈值
    uint32_t suspectThresholdMs() const { return m_suspectThresholdMs; }

private:
    uint32_t m_intervalMs;
    uint32_t m_timeoutMs;
    uint32_t m_maxMissedCount;
    uint32_t m_suspectThresholdMs;
};

#endif // HEARTBEAT_POLICY_H
