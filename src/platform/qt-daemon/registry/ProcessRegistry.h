#ifndef PROCESS_REGISTRY_H
#define PROCESS_REGISTRY_H

#include <QObject>
#include <QDateTime>
#include <QMap>
#include <QString>
#include <QProcess>

/**
 * @brief 受管进程注册表
 * 管理主/设备/数据进程注册信息（按进程名索引）
 */
class ProcessRegistry : public QObject
{
    Q_OBJECT

public:
    struct ProcessEntry {
        QString name;
        qint64 osPid = 0;
        QString executablePath;
        QString version;
        QDateTime registerTime;
        QProcess* process = nullptr;  // 如果由守护进程启动，保存QProcess指针
        uint32_t restartCount = 0;
    };

    explicit ProcessRegistry(QObject* parent = nullptr);
    ~ProcessRegistry();

    bool registerProcess(const QString& name, qint64 osPid,
                        const QString& executablePath = "", const QString& version = "");

    void unregisterProcess(const QString& name);

    void associateProcess(const QString& name, QProcess* process);

    ProcessEntry getProcess(const QString& name) const;

    QMap<QString, ProcessEntry> getAllProcesses() const { return m_processes; }

    bool isRegistered(const QString& name) const;

    void incrementRestartCount(const QString& name);

signals:
    void processRegistered(const QString& name);
    void processUnregistered(const QString& name);

private:
    QMap<QString, ProcessEntry> m_processes;
};

#endif // PROCESS_REGISTRY_H
