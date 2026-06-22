#include "ProcessRegistry.h"
#include "LoggerDll.h"
#include <QDateTime>

ProcessRegistry::ProcessRegistry(QObject* parent)
    : QObject(parent)
{
}

ProcessRegistry::~ProcessRegistry()
{
}

bool ProcessRegistry::registerProcess(const QString& name, qint64 osPid,
                                      const QString& executablePath, const QString& version)
{
    if (m_processes.contains(name)) {
        Logger_WarnM("system", "ProcessRegistry", "Process already registered: %s", qPrintable(name));
        return false;
    }

    ProcessEntry entry;
    entry.name = name;
    entry.osPid = osPid;
    entry.executablePath = executablePath;
    entry.version = version;
    entry.registerTime = QDateTime::currentDateTime();
    entry.process = nullptr;
    entry.restartCount = 0;

    m_processes[name] = entry;

    Logger_InfoM("system", "ProcessRegistry", "Registered process: %s PID: %lld",
        qPrintable(name), static_cast<long long>(osPid));
    emit processRegistered(name);
    return true;
}

void ProcessRegistry::unregisterProcess(const QString& name)
{
    if (!m_processes.contains(name)) {
        return;
    }

    m_processes.remove(name);

    Logger_InfoM("system", "ProcessRegistry", "Unregistered process: %s", qPrintable(name));
    emit processUnregistered(name);
}

void ProcessRegistry::associateProcess(const QString& name, QProcess* process)
{
    if (m_processes.contains(name)) {
        m_processes[name].process = process;
        Logger_DebugM("system", "ProcessRegistry", "Associated QProcess with registered process: %s", qPrintable(name));
    }
}

ProcessRegistry::ProcessEntry ProcessRegistry::getProcess(const QString& name) const
{
    if (m_processes.contains(name)) {
        return m_processes.value(name);
    }
    return ProcessEntry();
}

bool ProcessRegistry::isRegistered(const QString& name) const
{
    return m_processes.contains(name);
}

void ProcessRegistry::incrementRestartCount(const QString& name)
{
    if (m_processes.contains(name)) {
        m_processes[name].restartCount++;
        Logger_DebugM("system", "ProcessRegistry", "Incremented restart count for %s to %u",
            qPrintable(name), static_cast<unsigned>(m_processes[name].restartCount));
    }
}
