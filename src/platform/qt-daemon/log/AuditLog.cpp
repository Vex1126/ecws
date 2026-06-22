#include "AuditLog.h"
#include <QDir>
#include "LoggerDll.h"

AuditLog::AuditLog(QObject* parent)
    : QObject(parent)
    , m_auditFile(nullptr)
    , m_auditStream(nullptr)
    , m_initialized(false)
{
}

AuditLog::~AuditLog()
{
    if (m_auditStream) {
        m_auditStream->flush();
        delete m_auditStream;
        m_auditStream = nullptr;
    }

    if (m_auditFile) {
        m_auditFile->close();
        delete m_auditFile;
        m_auditFile = nullptr;
    }
}

bool AuditLog::initialize(const QString& auditFilePath)
{
    if (m_initialized) {
        return true;
    }

    // 确保目录存在
    QFileInfo fileInfo(auditFilePath);
    QDir dir = fileInfo.dir();
    if (!dir.exists()) {
        dir.mkpath(".");
    }

    m_auditFile = new QFile(auditFilePath, this);
    if (!m_auditFile->open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text)) {
        Logger_WarnM("system", "AuditLog", "Failed to open audit log file: %s", qPrintable(auditFilePath));
        return false;
    }

    m_auditStream = new QTextStream(m_auditFile);
    m_initialized = true;
    return true;
}

void AuditLog::logEvent(AuditEvent event, const QString& details)
{
    QMutexLocker locker(&m_mutex);

    QString timestamp = QDateTime::currentDateTime().toString("yyyy-MM-dd hh:mm:ss.zzz");
    QString eventStr = eventToString(event);
    QString logLine = QString("[%1] [%2] %3\n").arg(timestamp, eventStr, details);

    writeToFile(logLine);
}

void AuditLog::logProcessStart(const QString& processName, qint64 pid)
{
    logEvent(ProcessStart, QString("Process started: %1 (PID: %2)").arg(processName).arg(pid));
}

void AuditLog::logProcessStop(const QString& processName, int exitCode)
{
    logEvent(ProcessStop, QString("Process stopped: %1 (Exit code: %2)").arg(processName).arg(exitCode));
}

void AuditLog::logProcessRestart(const QString& processName, uint32_t restartCount)
{
    logEvent(ProcessRestart, QString("Process restarted: %1 (Restart count: %2)").arg(processName).arg(restartCount));
}

void AuditLog::logProcessCrash(const QString& processName, const QString& reason)
{
    logEvent(ProcessCrash, QString("Process crashed: %1 (Reason: %2)").arg(processName, reason));
}

void AuditLog::logRecoveryAction(const QString& processName, const QString& action)
{
    logEvent(RecoveryAction, QString("Recovery action: %1 -> %2").arg(processName, action));
}

QString AuditLog::eventToString(AuditEvent event) const
{
    switch (event) {
    case ProcessStart: return "PROCESS_START";
    case ProcessStop: return "PROCESS_STOP";
    case ProcessRestart: return "PROCESS_RESTART";
    case ProcessCrash: return "PROCESS_CRASH";
    case RecoveryAction: return "RECOVERY_ACTION";
    case ConfigurationChange: return "CONFIG_CHANGE";
    case SystemShutdown: return "SYSTEM_SHUTDOWN";
    default: return "UNKNOWN";
    }
}

void AuditLog::writeToFile(const QString& logLine)
{
    if (m_auditStream && m_initialized) {
        *m_auditStream << logLine;
        m_auditStream->flush();
    }
}
