#ifndef CONFIG_LOADER_H
#define CONFIG_LOADER_H

#include <QString>
#include <QList>
#include "supervisor/SupervisorConfig.h"
#include "config/ProcessConfigDef.h"

/**
 * @brief 配置加载器：JSON 文件（supervisor.json / processes.json），无 SQLite
 */
class ConfigLoader
{
public:
    ConfigLoader() = default;
    ~ConfigLoader() = default;

    /// 默认目录：\<applicationDir\>/config/daemon/
    static QString defaultDaemonConfigDir();

    /// 加载 Supervisor 配置（configDir 为目录路径）
    bool loadConfig(SupervisorConfig& config, const QString& configDir);

    /// 保存 Supervisor 配置
    bool saveConfig(const SupervisorConfig& config, const QString& configDir);

    /// 加载进程列表
    bool loadProcessConfigs(QList<ProcessConfigDef>& configs, const QString& configDir);

    /// 保存进程列表
    bool saveProcessConfigs(const QList<ProcessConfigDef>& configs, const QString& configDir);
};

#endif
