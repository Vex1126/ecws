#include "Backoff.h"

Backoff::Backoff(uint32_t initialDelayMs, uint32_t maxDelayMs, double multiplier)
    : m_initialDelayMs(initialDelayMs)
    , m_maxDelayMs(maxDelayMs)
    , m_multiplier(multiplier)
    , m_currentDelay(initialDelayMs)
{
}

void Backoff::backoff()
{
    m_currentDelay = static_cast<uint32_t>(m_currentDelay * m_multiplier);
    if (m_currentDelay > m_maxDelayMs) {
        m_currentDelay = m_maxDelayMs;
    }
}

void Backoff::reset()
{
    m_currentDelay = m_initialDelayMs;
}
