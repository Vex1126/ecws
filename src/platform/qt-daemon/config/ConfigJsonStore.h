#ifndef CONFIG_JSON_STORE_H
#define CONFIG_JSON_STORE_H

#include <QString>
#include <QList>
#include "supervisor/SupervisorConfig.h"
#include "config/ProcessConfigDef.h"

/**
 * @brief 守护进程配置：JSON 文件存储（无 SQLite）
 * 目录内包含 supervisor.json、processes.json
 */
class ConfigJsonStore
{
public:
    ConfigJsonStore() = default;

    /// 初始化配置目录（不存在则创建默认 JSON）
    bool init(const QString& configDir);

    bool loadConfig(SupervisorConfig& config) const;
    bool saveConfig(const SupervisorConfig& config) const;

    bool loadProcessConfigs(QList<ProcessConfigDef>& configs) const;
    bool saveProcessConfigs(const QList<ProcessConfigDef>& configs) const;

private:
    QString supervisorPath() const { return m_configDir + QStringLiteral("/supervisor.json"); }
    QString processesPath() const { return m_configDir + QStringLiteral("/processes.json"); }

    bool writeDefaultSupervisorFile() const;
    bool writeDefaultProcessesFile() const;

    QString m_configDir{};
};

#endif
