#ifndef BACKOFF_H
#define BACKOFF_H

#include <cstdint>

/**
 * @brief 指数退避算法
 */
class Backoff
{
public:
    explicit Backoff(uint32_t initialDelayMs = 1000, uint32_t maxDelayMs = 30000, double multiplier = 2.0);

    // 获取当前延迟时间
    uint32_t currentDelay() const { return m_currentDelay; }

    // 执行退避（增加延迟）
    void backoff();

    // 重置退避
    void reset();

private:
    uint32_t m_initialDelayMs;
    uint32_t m_maxDelayMs;
    double m_multiplier;
    uint32_t m_currentDelay;
};

#endif // BACKOFF_H
