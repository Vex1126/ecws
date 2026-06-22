#ifndef SYSTEM_MONITOR_H
#define SYSTEM_MONITOR_H

#include <QObject>
#include <QTimer>

/**
 * @brief 系统监控
 * 监控CPU、内存、FD、句柄等系统资源
 */
class SystemMonitor : public QObject
{
    Q_OBJECT

public:
    struct SystemMetrics {
        double cpuPercent;
        double memoryPercent;
        uint32_t fileDescriptors;
        uint64_t memoryUsedBytes;
        uint64_t memoryTotalBytes;
    };

    explicit SystemMonitor(QObject* parent = nullptr);
    ~SystemMonitor();

    bool start(uint32_t intervalMs = 5000);
    void stop();

    SystemMetrics currentMetrics() const { return m_currentMetrics; }

signals:
    void metricsUpdated(const SystemMetrics& metrics);
    void resourceWarning(const QString& resource, double value);

private slots:
    void updateMetrics();

private:
    void collectMetrics();
    void checkThresholds();

    QTimer* m_timer;
    SystemMetrics m_currentMetrics;
    double m_maxCpuPercent;
    double m_maxMemoryPercent;
    uint32_t m_maxFileDescriptors;
};

#endif // SYSTEM_MONITOR_H
