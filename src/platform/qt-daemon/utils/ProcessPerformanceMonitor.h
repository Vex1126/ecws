#ifndef PROCESS_PERFORMANCE_MONITOR_H
#define PROCESS_PERFORMANCE_MONITOR_H

#include <QObject>
#include <QTimer>

/**
 * @brief 进程性能监控器
 * 监控指定进程的 CPU 和内存使用率
 */
class ProcessPerformanceMonitor : public QObject
{
    Q_OBJECT

public:
    explicit ProcessPerformanceMonitor(QObject* parent = nullptr);
    ~ProcessPerformanceMonitor();

    void startMonitoring(qint64 pid, int intervalMs = 2000);
    void stopMonitoring();

    double getCpuUsage(qint64 pid) const;
    double getMemoryUsageMB(qint64 pid) const;

private slots:
    void onUpdate();

private:
    void collectMetrics(qint64 pid);

    QTimer* m_timer;
    qint64 m_monitoredPid;
    double m_cpuUsage;
    double m_memoryUsageMB;

#ifdef Q_OS_WIN
    qint64 m_lastCpuTime;
    qint64 m_lastSysTime;
#else
    qint64 m_lastTotalProcess;
    qint64 m_lastTotalSystem;
#endif
};

#endif // PROCESS_PERFORMANCE_MONITOR_H
