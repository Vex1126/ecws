#include "SupervisorQmlBridge.h"
#include "Supervisor.h"

SupervisorQmlBridge::SupervisorQmlBridge(Supervisor *supervisor, QObject *parent)
    : QObject(parent)
    , m_supervisor(supervisor)
{
}

bool SupervisorQmlBridge::isShuttingDown() const
{
    return m_supervisor && m_supervisor->isShuttingDown();
}

void SupervisorQmlBridge::shutdownAllProcesses()
{
    if (m_supervisor)
        m_supervisor->shutdownAllProcesses();
}

void SupervisorQmlBridge::restartProcessByName(const QString &processName)
{
    if (m_supervisor)
        m_supervisor->restartProcessByName(processName);
}

void SupervisorQmlBridge::startProcessByName(const QString &processName)
{
    if (m_supervisor)
        m_supervisor->startProcessByName(processName);
}

void SupervisorQmlBridge::stopProcessByName(const QString &processName)
{
    if (m_supervisor)
        m_supervisor->stopProcessByName(processName);
}

void SupervisorQmlBridge::setProcessUiVisible(const QString &processName, bool visible)
{
    if (m_supervisor)
        m_supervisor->setProcessUiVisible(processName, visible);
}

QString SupervisorQmlBridge::pollProcessLog(const QString &processName)
{
    if (!m_supervisor)
        return QString();
    return m_supervisor->pollProcessLog(processName);
}
