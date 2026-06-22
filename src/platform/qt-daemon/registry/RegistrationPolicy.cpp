#include "RegistrationPolicy.h"
#include "config/ProcessConfigDef.h"
#include "config/ProcessConfigMapping.h"

bool RegistrationPolicy::isAllowed(const QString& name, const QList<ProcessConfigDef>& configs)
{
    return !isDaemonSelfProcessName(name, configs);
}

bool RegistrationPolicy::isAllowed(const QString& name)
{
    return !isDaemonProcessConfigName(name);
}

int RegistrationPolicy::getStartupOrder(const QString& name, const QList<ProcessConfigDef>& configs)
{
    for (const auto& c : configs) {
        if (c.name == name)
            return c.startupOrder;
    }
    return 999;
}

QList<QString> RegistrationPolicy::getDependencies(const QString& name, const QList<ProcessConfigDef>& configs)
{
    for (const auto& c : configs) {
        if (c.name == name)
            return c.dependsOn;
    }
    return {};
}

bool RegistrationPolicy::checkDependencies(const QString& name, const QList<QString>& runningProcessNames,
                                         const QList<ProcessConfigDef>& configs)
{
    const QList<QString> deps = getDependencies(name, configs);
    for (const QString& dep : deps) {
        bool ok = false;
        for (const QString& r : runningProcessNames) {
            if (r == dep) {
                ok = true;
                break;
            }
        }
        if (!ok)
            return false;
    }
    return true;
}
