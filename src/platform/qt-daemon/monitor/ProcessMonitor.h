#ifndef PROCESS_MONITOR_H
#define PROCESS_MONITOR_H

#include <QObject>
#include <QProcess>
#include <QMap>
#include <QString>
#include <QDateTime>
#include <QTimer>

/**
 * @brief 子进程状态监控
 */
class ProcessMonitor : public QObject
{
    Q_OBJECT

public:
    struct ProcessInfo {
        QString name;
        qint64 pid;
        QProcess::ProcessState state;
        int exitCode;
        QProcess::ExitStatus exitStatus;
        QDateTime startTime;
        QDateTime lastUpdateTime;
    };

    explicit ProcessMonitor(QObject* parent = nullptr);
    ~ProcessMonitor();

    // 注册进程（通过QProcess指针）
    void registerProcess(const QString& name, QProcess* process);
    
    // 注册进程（通过PID，用于独立启动的进程）
    void registerProcessByPid(const QString& name, qint64 pid);

    // 注销进程
    void unregisterProcess(const QString& name);

    // 获取进程信息
    ProcessInfo getProcessInfo(const QString& name) const;

    // 获取所有进程信息
    QMap<QString, ProcessInfo> getAllProcessInfo() const { return m_processes; }

signals:
    void processStateChanged(const QString& name, QProcess::ProcessState state);
    void processExited(const QString& name, int exitCode, QProcess::ExitStatus exitStatus);

private slots:
    void onProcessStateChanged(QProcess::ProcessState newState);
    void onProcessFinished(int exitCode, QProcess::ExitStatus exitStatus);

private:
    QMap<QString, ProcessInfo> m_processes;
    QMap<QProcess*, QString> m_processToName;
    QTimer* m_pidCheckTimer;  // 用于定期检查通过PID注册的进程状态
    void checkPidProcesses();  // 检查通过PID注册的进程是否还在运行
    bool isProcessRunningByPid(qint64 pid) const;  // 检查指定PID的进程是否还在运行
};

#endif // PROCESS_MONITOR_H
