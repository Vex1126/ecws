#include "SystemMonitor.h"
#include <QElapsedTimer>
#include "LoggerDll.h"
#ifdef Q_OS_WIN
#include <windows.h>
#include <psapi.h>
#else
#include <unistd.h>
#include <sys/resource.h>
#endif

SystemMonitor::SystemMonitor(QObject* parent)
    : QObject(parent)
    , m_timer(new QTimer(this))
    , m_maxCpuPercent(90.0)
    , m_maxMemoryPercent(85.0)
    , m_maxFileDescriptors(1024)
{
    m_currentMetrics = SystemMetrics{0.0, 0.0, 0, 0, 0};
    m_timer->setSingleShot(false);
    connect(m_timer, &QTimer::timeout, this, &SystemMonitor::updateMetrics);
}

SystemMonitor::~SystemMonitor()
{
    stop();
}

bool SystemMonitor::start(uint32_t intervalMs)
{
    if (m_timer->isActive()) {
        return true;
    }

    m_timer->setInterval(static_cast<int>(intervalMs));
    m_timer->start();
    updateMetrics(); // 立即更新一次
    Logger_InfoM("system", "SystemMonitor", "System monitor started with interval %u ms", static_cast<unsigned>(intervalMs));
    return true;
}

void SystemMonitor::stop()
{
    if (m_timer->isActive()) {
        m_timer->stop();
        Logger_InfoM("system", "SystemMonitor", "System monitor stopped");
    }
}

void SystemMonitor::updateMetrics()
{
    collectMetrics();
    checkThresholds();
    emit metricsUpdated(m_currentMetrics);
}

void SystemMonitor::collectMetrics()
{
#ifdef Q_OS_WIN
    // Windows实现
    HANDLE hProcess = GetCurrentProcess();
    PROCESS_MEMORY_COUNTERS_EX pmc;
    if (GetProcessMemoryInfo(hProcess, (PROCESS_MEMORY_COUNTERS*)&pmc, sizeof(pmc))) {
        MEMORYSTATUSEX memInfo;
        memInfo.dwLength = sizeof(MEMORYSTATUSEX);
        GlobalMemoryStatusEx(&memInfo);

        m_currentMetrics.memoryUsedBytes = pmc.WorkingSetSize;
        m_currentMetrics.memoryTotalBytes = memInfo.ullTotalPhys;
        m_currentMetrics.memoryPercent = (static_cast<double>(pmc.WorkingSetSize) / memInfo.ullTotalPhys) * 100.0;
    }

    // CPU使用率需要更复杂的计算（简化实现）
    m_currentMetrics.cpuPercent = 0.0; // TODO: 实现CPU监控

    // 文件句柄数
    m_currentMetrics.fileDescriptors = 0; // TODO: 实现FD监控
#else
    // Linux实现
    struct rusage usage;
    if (getrusage(RUSAGE_SELF, &usage) == 0) {
        // 内存使用
        long pageSize = sysconf(_SC_PAGESIZE);
        long numPages = sysconf(_SC_PHYS_PAGES);
        m_currentMetrics.memoryTotalBytes = pageSize * numPages;
        m_currentMetrics.memoryUsedBytes = usage.ru_maxrss * 1024; // KB to bytes
        m_currentMetrics.memoryPercent = (static_cast<double>(m_currentMetrics.memoryUsedBytes) / m_currentMetrics.memoryTotalBytes) * 100.0;
    }

    // CPU使用率（简化实现）
    m_currentMetrics.cpuPercent = 0.0; // TODO: 实现CPU监控

    // 文件描述符数
    struct rlimit rlim;
    if (getrlimit(RLIMIT_NOFILE, &rlim) == 0) {
        m_currentMetrics.fileDescriptors = static_cast<uint32_t>(rlim.rlim_cur);
    }
#endif
}

void SystemMonitor::checkThresholds()
{
    if (m_currentMetrics.cpuPercent > m_maxCpuPercent) {
        emit resourceWarning("CPU", m_currentMetrics.cpuPercent);
    }
    if (m_currentMetrics.memoryPercent > m_maxMemoryPercent) {
        emit resourceWarning("Memory", m_currentMetrics.memoryPercent);
    }
    if (m_currentMetrics.fileDescriptors > m_maxFileDescriptors) {
        emit resourceWarning("FileDescriptors", static_cast<double>(m_currentMetrics.fileDescriptors));
    }
}
