#ifndef SUPERVISOR_CONTEXT_H
#define SUPERVISOR_CONTEXT_H

#include "SupervisorConfig.h"
#include "config/ProcessConfigDef.h"
#include <QObject>
#include <QDateTime>
#include <QMap>
#include <QList>
#include <QString>
#include <QProcess>
#include <memory>

class SupervisorConfig;
class ProcessRegistry;
class HeartbeatTracker;
class SystemMonitor;

/**
 * @brief 守护进程全局运行态上下文
 * 包含只读配置和运行时状态信息
 */
class SupervisorContext : public QObject
{
    Q_OBJECT

public:
    explicit SupervisorContext(QObject* parent = nullptr);
    ~SupervisorContext();

    // 配置访问（只读）
    const SupervisorConfig& config() const { return m_config; }
    SupervisorConfig& config() { return m_config; }

    // 运行状态（守护进程主备 = master/slave，与业务进程 primary 无关）
    bool isMasterDaemon() const { return m_isMaster; }
    void setMasterDaemon(bool master) { m_isMaster = master; }

    // 进程注册表访问
    ProcessRegistry* registry() const { return m_registry; }
    void setRegistry(ProcessRegistry* registry) { m_registry = registry; }
    
    // 关闭标志
    bool isShuttingDown() const { return m_shuttingDown; }
    void setShuttingDown(bool shuttingDown) { m_shuttingDown = shuttingDown; }

    // 心跳追踪器访问
    HeartbeatTracker* heartbeatTracker() const { return m_heartbeatTracker; }
    void setHeartbeatTracker(HeartbeatTracker* tracker) { m_heartbeatTracker = tracker; }

    // 系统监控访问
    SystemMonitor* systemMonitor() const { return m_systemMonitor; }
    void setSystemMonitor(SystemMonitor* monitor) { m_systemMonitor = monitor; }

    // 启动时间
    QDateTime startTime() const { return m_startTime; }

    // 守护进程PID
    qint64 daemonPid() const { return m_daemonPid; }
    void setDaemonPid(qint64 pid) { m_daemonPid = pid; }

    // 进程配置（从 config/daemon/processes.json 加载）
    const QList<ProcessConfigDef>& processConfigs() const { return m_processConfigs; }
    void setProcessConfigs(const QList<ProcessConfigDef>& configs) { m_processConfigs = configs; }

private:
    SupervisorConfig m_config;
    bool m_isMaster;
    QDateTime m_startTime;
    qint64 m_daemonPid;

    // 组件引用（不拥有所有权）
    ProcessRegistry* m_registry;
    
    // 是否正在关闭所有进程
    bool m_shuttingDown;
    HeartbeatTracker* m_heartbeatTracker;
    SystemMonitor* m_systemMonitor;

    QList<ProcessConfigDef> m_processConfigs;
};

#endif // SUPERVISOR_CONTEXT_H
