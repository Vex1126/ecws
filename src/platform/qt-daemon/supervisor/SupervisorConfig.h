#ifndef SUPERVISOR_CONFIG_H
#define SUPERVISOR_CONFIG_H

#include <QString>
#include <QTime>
#include <cstdint>

/**
 * @brief 守护进程配置类
 * 包含超时、重启策略、阈值等配置参数
 */
class SupervisorConfig
{
public:
    // 心跳配置
    struct HeartbeatConfig {
        uint32_t intervalMs = 2000;          // 心跳发送间隔（毫秒）
        uint32_t timeoutMs = 10000;          // 心跳超时阈值（毫秒）
        uint32_t maxMissedCount = 3;          // 最大容忍丢失次数
        uint32_t suspectThresholdMs = 8000;  // 进入Suspect状态的阈值
    };

    // 恢复策略配置
    struct RecoveryConfig {
        uint32_t maxRestartAttempts = 5;     // 最大重启尝试次数
        uint32_t cooldownPeriodMs = 5000;    // 冷却时间（毫秒）
        uint32_t backoffMultiplier = 2;       // 退避倍数
        uint32_t maxBackoffMs = 30000;        // 最大退避时间（毫秒）
        bool enableEscalation = true;         // 是否启用升级处理
    };

    // 进程启动配置
    struct ProcessStartConfig {
        uint32_t startupTimeoutMs = 10000;    // 启动超时时间
        uint32_t shutdownTimeoutMs = 5000;    // 关闭超时时间
        bool autoRestart = true;              // 是否自动重启
    };

    // 系统监控配置
    struct MonitorConfig {
        uint32_t checkIntervalMs = 5000;      // 监控检查间隔
        double maxCpuPercent = 90.0;          // 最大CPU使用率阈值
        double maxMemoryPercent = 85.0;       // 最大内存使用率阈值
        uint32_t maxFileDescriptors = 1024;   // 最大文件描述符数
    };

    /// 运行时标识（supervisor.json identity；exe 名主要用于文档/兼容，进程枚举用 applicationFilePath）
    struct IdentityConfig {
        QString executableBasename = QStringLiteral("ecws-daemon");
        QString lockFileBasename = QStringLiteral("ecws_daemon.lock");
        QString ipcServerName = QStringLiteral("ecws_daemon");
    };

    SupervisorConfig();
    ~SupervisorConfig() = default;

    // 加载默认配置
    void loadDefaults();

    // 配置访问器
    const HeartbeatConfig& heartbeat() const { return m_heartbeat; }
    const RecoveryConfig& recovery() const { return m_recovery; }
    const ProcessStartConfig& processStart() const { return m_processStart; }
    const MonitorConfig& monitor() const { return m_monitor; }
    const IdentityConfig& identity() const { return m_identity; }

    // 配置修改器
    HeartbeatConfig& heartbeat() { return m_heartbeat; }
    RecoveryConfig& recovery() { return m_recovery; }
    ProcessStartConfig& processStart() { return m_processStart; }
    MonitorConfig& monitor() { return m_monitor; }
    IdentityConfig& identity() { return m_identity; }

private:
    HeartbeatConfig m_heartbeat;
    RecoveryConfig m_recovery;
    ProcessStartConfig m_processStart;
    MonitorConfig m_monitor;
    IdentityConfig m_identity;
};

#endif // SUPERVISOR_CONFIG_H
