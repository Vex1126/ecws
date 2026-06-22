#ifndef HEARTBEAT_TYPES_H
#define HEARTBEAT_TYPES_H

#include <QDateTime>
#include <QMap>
#include <QString>

/**
 * @brief 心跳包定义和数据结构
 */

struct HeartbeatPacket
{
    QString processName;       ///< 发送方进程配置名（processes.json 的 name）
    uint64_t timestampMs = 0;  // 单调时间戳（毫秒）
    uint64_t sequence = 0;     // 序列号（允许回绕）
    QDateTime receiveTime;     // 接收时间（用于计算延迟）
    qint64 pid = 0;            // 进程PID
    double cpuUsage = 0.0;     // CPU使用率（%）
    double memoryUsageMB = 0.0; // 内存使用（MB）

    HeartbeatPacket() = default;
};

struct HeartbeatStats
{
    uint64_t totalReceived = 0;
    uint64_t totalMissed = 0;
    uint64_t lastSequence = 0;
    QDateTime lastReceiveTime;
    uint32_t consecutiveMissed = 0;

    HeartbeatStats() = default;
};

#endif // HEARTBEAT_TYPES_H
