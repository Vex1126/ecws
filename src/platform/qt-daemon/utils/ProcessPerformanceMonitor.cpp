#include "ProcessPerformanceMonitor.h"
#include <QRegularExpression>

#ifdef Q_OS_WIN
#include <windows.h>
#include <psapi.h>
#else
#include <unistd.h>
#include <sys/resource.h>
#include <sys/times.h>
#include <QFile>
#endif

ProcessPerformanceMonitor::ProcessPerformanceMonitor(QObject* parent)
    : QObject(parent)
    , m_timer(new QTimer(this))
    , m_monitoredPid(0)
    , m_cpuUsage(0.0)
    , m_memoryUsageMB(0.0)
#ifdef Q_OS_WIN
    , m_lastCpuTime(0)
    , m_lastSysTime(0)
#else
    , m_lastTotalProcess(0)
    , m_lastTotalSystem(0)
#endif
{
    connect(m_timer, &QTimer::timeout, this, &ProcessPerformanceMonitor::onUpdate);
}

ProcessPerformanceMonitor::~ProcessPerformanceMonitor()
{
    stopMonitoring();
}

void ProcessPerformanceMonitor::startMonitoring(qint64 pid, int intervalMs)
{
    stopMonitoring();
    m_monitoredPid = pid;
    m_cpuUsage = 0.0;
    m_memoryUsageMB = 0.0;
#ifdef Q_OS_WIN
    m_lastCpuTime = 0;
    m_lastSysTime = 0;
#else
    m_lastTotalProcess = 0;
    m_lastTotalSystem = 0;
#endif
    m_timer->setInterval(intervalMs);
    m_timer->start();
    onUpdate();
}

void ProcessPerformanceMonitor::stopMonitoring()
{
    m_timer->stop();
    m_monitoredPid = 0;
}

double ProcessPerformanceMonitor::getCpuUsage(qint64 pid) const
{
    Q_UNUSED(pid)
    return m_cpuUsage;
}

double ProcessPerformanceMonitor::getMemoryUsageMB(qint64 pid) const
{
    Q_UNUSED(pid)
    return m_memoryUsageMB;
}

void ProcessPerformanceMonitor::onUpdate()
{
    collectMetrics(m_monitoredPid);
}

void ProcessPerformanceMonitor::collectMetrics(qint64 pid)
{
    if (pid <= 0) {
        return;
    }

#ifdef Q_OS_WIN
    HANDLE hProcess = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_VM_READ, FALSE, static_cast<DWORD>(pid));
    if (!hProcess) {
        m_cpuUsage = 0.0;
        m_memoryUsageMB = 0.0;
        return;
    }

    PROCESS_MEMORY_COUNTERS_EX pmc;
    if (GetProcessMemoryInfo(hProcess, (PROCESS_MEMORY_COUNTERS*)&pmc, sizeof(pmc))) {
        m_memoryUsageMB = static_cast<double>(pmc.WorkingSetSize) / (1024.0 * 1024.0);
    } else {
        m_memoryUsageMB = 0.0;
    }

    // CPU: 使用 FILETIME 计算（简化实现，需要两次采样）
    FILETIME creationTime, exitTime, kernelTime, userTime;
    if (GetProcessTimes(hProcess, &creationTime, &exitTime, &kernelTime, &userTime)) {
        qint64 currentCpu = (static_cast<qint64>(userTime.dwHighDateTime) << 32 | userTime.dwLowDateTime)
                         + (static_cast<qint64>(kernelTime.dwHighDateTime) << 32 | kernelTime.dwLowDateTime);
        qint64 currentSys = GetTickCount64() * 10000;

        if (m_lastCpuTime > 0 && m_lastSysTime > 0) {
            qint64 cpuDelta = currentCpu - m_lastCpuTime;
            qint64 sysDelta = currentSys - m_lastSysTime;
            if (sysDelta > 0) {
                m_cpuUsage = (static_cast<double>(cpuDelta) / sysDelta) * 100.0;
                if (m_cpuUsage > 100.0) m_cpuUsage = 100.0;
            }
        }
        m_lastCpuTime = currentCpu;
        m_lastSysTime = currentSys;
    }

    CloseHandle(hProcess);
#else
    QString statPath = QString("/proc/%1/stat").arg(pid);
    QFile statFile(statPath);
    if (!statFile.open(QIODevice::ReadOnly)) {
        m_cpuUsage = 0.0;
        m_memoryUsageMB = 0.0;
        return;
    }

    QByteArray statData = statFile.readAll();
    statFile.close();

    QStringList parts = QString::fromUtf8(statData).split(' ', Qt::SkipEmptyParts);
    if (parts.size() >= 15) {
        qint64 utime = parts[13].toLongLong();
        qint64 stime = parts[14].toLongLong();
        qint64 totalProcess = utime + stime;

        struct tms tmsBuf;
        qint64 totalSystem = times(&tmsBuf);

        if (m_lastTotalProcess > 0 && m_lastTotalSystem > 0) {
            qint64 processDelta = totalProcess - m_lastTotalProcess;
            qint64 systemDelta = totalSystem - m_lastTotalSystem;
            if (systemDelta > 0) {
                m_cpuUsage = (static_cast<double>(processDelta) / systemDelta) * 100.0 * sysconf(_SC_NPROCESSORS_ONLN);
                if (m_cpuUsage > 100.0) m_cpuUsage = 100.0;
            }
        }
        m_lastTotalProcess = totalProcess;
        m_lastTotalSystem = totalSystem;
    }

    QString statusPath = QString("/proc/%1/status").arg(pid);
    QFile statusFile(statusPath);
    if (statusFile.open(QIODevice::ReadOnly)) {
        while (!statusFile.atEnd()) {
            QByteArray line = statusFile.readLine();
            if (line.startsWith("VmRSS:")) {
                QStringList parts = QString::fromUtf8(line).split(QRegularExpression("\\s+"));
                if (parts.size() >= 2) {
                    m_memoryUsageMB = parts[1].toDouble() / 1024.0;
                }
                break;
            }
        }
        statusFile.close();
    }
#endif
}
