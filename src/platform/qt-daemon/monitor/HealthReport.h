#ifndef HEALTH_REPORT_H
#define HEALTH_REPORT_H

#include <QObject>
#include <QJsonObject>
#include "SystemMonitor.h"
#include "ProcessMonitor.h"

/**
 * @brief 对外健康状态汇总
 */
class HealthReport : public QObject
{
    Q_OBJECT

public:
    explicit HealthReport(SystemMonitor* systemMonitor, ProcessMonitor* processMonitor, QObject* parent = nullptr);

    // 生成健康报告
    QJsonObject generateReport() const;

    // 获取整体健康状态
    enum HealthStatus {
        Healthy,
        Warning,
        Critical
    };

    HealthStatus overallStatus();

signals:
    void healthStatusChanged(HealthStatus status);

private:
    SystemMonitor* m_systemMonitor;
    ProcessMonitor* m_processMonitor;
    HealthStatus m_lastStatus;
};

#endif // HEALTH_REPORT_H
