#ifndef COOLDOWN_TIMER_H
#define COOLDOWN_TIMER_H

#include <QObject>
#include <QTimer>
#include <QMap>
#include <QString>
#include <QDateTime>

/**
 * @brief 冷却时间控制
 * 防止进程频繁重启
 */
class CooldownTimer : public QObject
{
    Q_OBJECT

public:
    explicit CooldownTimer(QObject* parent = nullptr);

    // 检查是否在冷却期内
    bool isInCooldown(const QString& processName) const;

    // 开始冷却期
    void startCooldown(const QString& processName, uint32_t durationMs);

    // 清除冷却期
    void clearCooldown(const QString& processName);

    // 设置默认冷却时间
    void setDefaultCooldown(uint32_t durationMs) { m_defaultCooldownMs = durationMs; }

signals:
    void cooldownExpired(const QString& processName);

private slots:
    void onCooldownExpired();

private:
    struct CooldownInfo {
        QDateTime startTime;
        uint32_t durationMs;
        QTimer* timer;
    };

    QMap<QString, CooldownInfo> m_cooldowns;
    uint32_t m_defaultCooldownMs;
};

#endif // COOLDOWN_TIMER_H
