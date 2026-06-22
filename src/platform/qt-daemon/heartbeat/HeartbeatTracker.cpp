#include "HeartbeatTracker.h"

HeartbeatTracker::HeartbeatTracker(const HeartbeatPolicy& policy, QObject* parent)
    : QObject(parent)
    , m_policy(policy)
{
}

void HeartbeatTracker::recordHeartbeat(const QString& processName, const HeartbeatPacket& packet)
{
    if (processName.isEmpty())
        return;

    ProcessHeartbeatInfo& info = m_processInfo[processName];

    // 检查序列号连续性
    if (info.stats.totalReceived > 0) {
        uint64_t expectedSeq = info.stats.lastSequence + 1;
        if (packet.sequence != expectedSeq && packet.sequence != 0) {
            uint64_t missed = packet.sequence > expectedSeq ? (packet.sequence - expectedSeq) : 0;
            info.stats.totalMissed += missed;
            info.stats.consecutiveMissed = 0;
        }
    }

    info.stats.totalReceived++;
    info.stats.lastSequence = packet.sequence;
    info.stats.lastReceiveTime = QDateTime::currentDateTime();
    info.stats.consecutiveMissed = 0;
    info.lastTimestampMs = packet.timestampMs;
    info.lastReceiveTime = packet.receiveTime;

    emit heartbeatReceived(processName);
}

bool HeartbeatTracker::checkTimeout(const QString& processName, uint64_t currentMs) const
{
    if (!m_processInfo.contains(processName)) {
        return false;
    }

    const ProcessHeartbeatInfo& info = m_processInfo.value(processName);
    return m_policy.isTimeout(info.lastTimestampMs, currentMs);
}

QDateTime HeartbeatTracker::lastHeartbeatTime(const QString& processName) const
{
    if (m_processInfo.contains(processName)) {
        return m_processInfo.value(processName).lastReceiveTime;
    }
    return QDateTime();
}

HeartbeatStats HeartbeatTracker::getStats(const QString& processName) const
{
    if (m_processInfo.contains(processName)) {
        return m_processInfo.value(processName).stats;
    }
    return HeartbeatStats();
}

uint32_t HeartbeatTracker::getMissedCount(const QString& processName) const
{
    if (m_processInfo.contains(processName)) {
        return m_processInfo.value(processName).stats.consecutiveMissed;
    }
    return 0;
}

void HeartbeatTracker::resetStats(const QString& processName)
{
    if (m_processInfo.contains(processName)) {
        m_processInfo[processName] = ProcessHeartbeatInfo();
    }
}
