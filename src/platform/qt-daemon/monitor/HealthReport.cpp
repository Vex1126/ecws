#include "HealthReport.h"
#include <QJsonArray>

HealthReport::HealthReport(SystemMonitor* systemMonitor, ProcessMonitor* processMonitor, QObject* parent)
    : QObject(parent)
    , m_systemMonitor(systemMonitor)
    , m_processMonitor(processMonitor)
    , m_lastStatus(Healthy)
{
}

QJsonObject HealthReport::generateReport() const
{
    QJsonObject report;

    // 系统指标
    if (m_systemMonitor) {
        SystemMonitor::SystemMetrics metrics = m_systemMonitor->currentMetrics();
        QJsonObject system;
        system["cpuPercent"] = metrics.cpuPercent;
        system["memoryPercent"] = metrics.memoryPercent;
        system["fileDescriptors"] = static_cast<int>(metrics.fileDescriptors);
        report["system"] = system;
    }

    // 进程状态
    if (m_processMonitor) {
        QJsonArray processes;
        QMap<QString, ProcessMonitor::ProcessInfo> processInfo = m_processMonitor->getAllProcessInfo();
        for (auto it = processInfo.begin(); it != processInfo.end(); ++it) {
            QJsonObject proc;
            proc["name"] = it.value().name;
            proc["pid"] = static_cast<qint64>(it.value().pid);
            proc["state"] = static_cast<int>(it.value().state);
            processes.append(proc);
        }
        report["processes"] = processes;
    }

    // 整体状态（不调用 overallStatus，因为 generateReport 是 const 函数）
    HealthStatus status = Healthy;
    if (m_systemMonitor) {
        SystemMonitor::SystemMetrics metrics = m_systemMonitor->currentMetrics();
        if (metrics.cpuPercent > 90.0 || metrics.memoryPercent > 90.0) {
            status = Critical;
        } else if (metrics.cpuPercent > 70.0 || metrics.memoryPercent > 70.0) {
            status = Warning;
        }
    }
    if (m_processMonitor) {
        QMap<QString, ProcessMonitor::ProcessInfo> processInfo = m_processMonitor->getAllProcessInfo();
        for (auto it = processInfo.begin(); it != processInfo.end(); ++it) {
            if (it.value().state != QProcess::Running) {
                status = Critical;
                break;
            }
        }
    }
    report["status"] = static_cast<int>(status);

    return report;
}

HealthReport::HealthStatus HealthReport::overallStatus()
{
    HealthStatus status = Healthy;

    // 检查系统指标
    if (m_systemMonitor) {
        SystemMonitor::SystemMetrics metrics = m_systemMonitor->currentMetrics();
        if (metrics.cpuPercent > 90.0 || metrics.memoryPercent > 90.0) {
            status = Critical;
        } else if (metrics.cpuPercent > 70.0 || metrics.memoryPercent > 70.0) {
            status = Warning;
        }
    }

    // 检查进程状态
    if (m_processMonitor) {
        QMap<QString, ProcessMonitor::ProcessInfo> processInfo = m_processMonitor->getAllProcessInfo();
        for (auto it = processInfo.begin(); it != processInfo.end(); ++it) {
            if (it.value().state != QProcess::Running) {
                status = Critical;
                break;
            }
        }
    }

    if (status != m_lastStatus) {
        m_lastStatus = status;
        emit healthStatusChanged(status);
    }

    return status;
}
