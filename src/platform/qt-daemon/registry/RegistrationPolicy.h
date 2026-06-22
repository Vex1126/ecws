#ifndef REGISTRATION_POLICY_H
#define REGISTRATION_POLICY_H

#include <QString>
#include <QList>

#include "config/ProcessConfigDef.h"

/**
 * @brief 进程注册策略（完全由 processes.json 中的条目决定）
 */
class RegistrationPolicy
{
public:
    static bool isAllowed(const QString& name);
    static bool isAllowed(const QString& name, const QList<ProcessConfigDef>& configs);
    static int getStartupOrder(const QString& name, const QList<ProcessConfigDef>& configs);
    static QList<QString> getDependencies(const QString& name, const QList<ProcessConfigDef>& configs);
    static bool checkDependencies(const QString& name, const QList<QString>& runningProcessNames,
                                  const QList<ProcessConfigDef>& configs);
};

#endif // REGISTRATION_POLICY_H
