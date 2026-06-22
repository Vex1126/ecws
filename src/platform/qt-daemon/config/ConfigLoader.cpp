#include "ConfigLoader.h"
#include "ConfigJsonStore.h"
#include "supervisor/SupervisorConfig.h"
#include <QCoreApplication>

QString ConfigLoader::defaultDaemonConfigDir()
{
    return QCoreApplication::applicationDirPath() + QStringLiteral("/config/daemon");
}

bool ConfigLoader::loadConfig(SupervisorConfig& config, const QString& configDir)
{
    ConfigJsonStore store;
    if (!store.init(configDir)) {
        return false;
    }
    return store.loadConfig(config);
}

bool ConfigLoader::saveConfig(const SupervisorConfig& config, const QString& configDir)
{
    ConfigJsonStore store;
    if (!store.init(configDir)) {
        return false;
    }
    return store.saveConfig(config);
}

bool ConfigLoader::loadProcessConfigs(QList<ProcessConfigDef>& configs, const QString& configDir)
{
    ConfigJsonStore store;
    if (!store.init(configDir)) {
        return false;
    }
    return store.loadProcessConfigs(configs);
}

bool ConfigLoader::saveProcessConfigs(const QList<ProcessConfigDef>& configs, const QString& configDir)
{
    ConfigJsonStore store;
    if (!store.init(configDir)) {
        return false;
    }
    return store.saveProcessConfigs(configs);
}
