#ifndef PROCESS_CONFIG_MAPPING_H
#define PROCESS_CONFIG_MAPPING_H

#include "ProcessConfigDef.h"
#include <QList>
#include <QString>

namespace DaemonProcessRoles {
inline constexpr const char kSelfMaster[] = "daemon-self-master";
inline constexpr const char kSelfSlave[] = "daemon-self-slave";
} // namespace DaemonProcessRoles

namespace DaemonDefaultNames {
inline constexpr const char kSelfMaster[] = "ecws-master";
inline constexpr const char kSelfSlave[] = "ecws-slave";
} // namespace DaemonDefaultNames

inline bool isLegacyDaemonSelfName(const QString& name)
{
    return name == QStringLiteral("daemon-master") || name == QStringLiteral("daemon-slave")
        || name == QStringLiteral("ecws-master") || name == QStringLiteral("ecws-slave");
}

inline bool isDaemonSelfProcessRole(const QString& role)
{
    return role == QLatin1String(DaemonProcessRoles::kSelfMaster)
        || role == QLatin1String(DaemonProcessRoles::kSelfSlave);
}

inline bool isDaemonSelfProcessConfig(const ProcessConfigDef& pc)
{
    if (isDaemonSelfProcessRole(pc.processRole))
        return true;
    if (!pc.processRole.isEmpty())
        return false;
    return isLegacyDaemonSelfName(pc.name);
}

inline bool isDaemonSelfMasterConfig(const ProcessConfigDef& pc)
{
    if (pc.processRole == QLatin1String(DaemonProcessRoles::kSelfMaster))
        return true;
    if (!pc.processRole.isEmpty())
        return false;
    return pc.name == QLatin1String(DaemonDefaultNames::kSelfMaster)
        || pc.name == QStringLiteral("daemon-master");
}

inline bool isDaemonSelfSlaveConfig(const ProcessConfigDef& pc)
{
    if (pc.processRole == QLatin1String(DaemonProcessRoles::kSelfSlave))
        return true;
    if (!pc.processRole.isEmpty())
        return false;
    return pc.name == QLatin1String(DaemonDefaultNames::kSelfSlave)
        || pc.name == QStringLiteral("daemon-slave");
}

inline bool isDaemonSelfProcessName(const QString& name, const QList<ProcessConfigDef>& configs)
{
    for (const ProcessConfigDef& pc : configs) {
        if (pc.name == name && isDaemonSelfProcessConfig(pc))
            return true;
    }
    return isLegacyDaemonSelfName(name);
}

inline QString processNameForRole(const QString& role, const QList<ProcessConfigDef>& configs)
{
    for (const ProcessConfigDef& pc : configs) {
        if (pc.processRole == role)
            return pc.name;
    }
    if (role == QLatin1String(DaemonProcessRoles::kSelfMaster))
        return QString::fromLatin1(DaemonDefaultNames::kSelfMaster);
    if (role == QLatin1String(DaemonProcessRoles::kSelfSlave))
        return QString::fromLatin1(DaemonDefaultNames::kSelfSlave);
    return QString();
}

inline const ProcessConfigDef* findProcessConfigByName(const QList<ProcessConfigDef>& configs,
                                                       const QString& name)
{
    for (const ProcessConfigDef& pc : configs) {
        if (pc.name == name)
            return &pc;
    }
    return nullptr;
}

/// @deprecated 使用 isDaemonSelfProcessName(name, configs) 或 isDaemonSelfProcessConfig(pc)
inline bool isDaemonProcessConfigName(const QString& name)
{
    return isLegacyDaemonSelfName(name);
}

#endif // PROCESS_CONFIG_MAPPING_H
