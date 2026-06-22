#ifndef TIME_UTILS_H
#define TIME_UTILS_H

#include <QDateTime>
#include <cstdint>

/**
 * @brief 时间工具函数
 */
class TimeUtils
{
public:
    // 获取当前时间戳（毫秒）
    static uint64_t currentTimeMs();

    // 获取单调时间戳（毫秒）
    static uint64_t monotonicTimeMs();

    // 格式化时间戳
    static QString formatTimestamp(uint64_t timestampMs);

    // 计算时间差（毫秒）
    static int64_t timeDiff(uint64_t startMs, uint64_t endMs);
};

#endif // TIME_UTILS_H
