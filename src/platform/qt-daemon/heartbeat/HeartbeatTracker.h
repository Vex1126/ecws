#ifndef HEARTBEAT_TRACKER_H
#define HEARTBEAT_TRACKER_H

#include <QObject>
#include <QMap>
#include <QDateTime>
#include <QString>
#include "HeartbeatTypes.h"
#include "HeartbeatPolicy.h"

class HeartbeatPolicy;

/**
 * @brief 心跳追踪器
 * 跟踪每个进程的最后到达时间、丢包统计（按进程名）
 */
class HeartbeatTracker : public QObject
{
    Q_OBJECT

public:
    explicit HeartbeatTracker(const HeartbeatPolicy& policy, QObject* parent = nullptr);

    void recordHeartbeat(const QString& processName, const HeartbeatPacket& packet);

    bool checkTimeout(const QString& processName, uint64_t currentMs) const;

    QDateTime lastHeartbeatTime(const QString& processName) const;

    HeartbeatStats getStats(const QString& processName) const;

    uint32_t getMissedCount(const QString& processName) const;

    void resetStats(const QString& processName);

signals:
    void heartbeatTimeout(const QString& processName);
    void heartbeatReceived(const QString& processName);

private:
    struct ProcessHeartbeatInfo
    {
        HeartbeatStats stats;
        uint64_t lastTimestampMs = 0;
        QDateTime lastReceiveTime;
    };

    const HeartbeatPolicy& m_policy;
    QMap<QString, ProcessHeartbeatInfo> m_processInfo;
};

#endif // HEARTBEAT_TRACKER_H
