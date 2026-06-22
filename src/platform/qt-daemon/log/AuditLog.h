#ifndef AUDIT_LOG_H
#define AUDIT_LOG_H

#include <QObject>
#include <QString>
#include <QDateTime>
#include <QFile>
#include <QTextStream>
#include <QMutex>

/**
 * @brief 审计日志
 * 记录重启/异常等重要事件
 */
class AuditLog : public QObject
{
    Q_OBJECT

public:
    enum AuditEvent {
        ProcessStart,
        ProcessStop,
        ProcessRestart,
        ProcessCrash,
        RecoveryAction,
        ConfigurationChange,
        SystemShutdown
    };

    explicit AuditLog(QObject* parent = nullptr);
    ~AuditLog();

    // 初始化审计日志文件
    bool initialize(const QString& auditFilePath);

    // 记录审计事件
    void logEvent(AuditEvent event, const QString& details);
    void logProcessStart(const QString& processName, qint64 pid);
    void logProcessStop(const QString& processName, int exitCode);
    void logProcessRestart(const QString& processName, uint32_t restartCount);
    void logProcessCrash(const QString& processName, const QString& reason);
    void logRecoveryAction(const QString& processName, const QString& action);

private:
    QString eventToString(AuditEvent event) const;
    void writeToFile(const QString& logLine);

    QFile* m_auditFile;
    QTextStream* m_auditStream;
    QMutex m_mutex;
    bool m_initialized;
};

#endif // AUDIT_LOG_H
