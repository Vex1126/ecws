#ifndef DAEMON_LOGGER_H
#define DAEMON_LOGGER_H

#include <QObject>
#include <QString>
#include <QMutex>

/**
 * @brief 守护进程业务日志（写入 LoggerDll，与全局 qDebug 汇流）
 */
class DaemonLogger : public QObject
{
    Q_OBJECT

public:
    enum LogLevel {
        Debug = 0,
        Info = 1,
        Warning = 2,
        Error = 3,
        Critical = 4
    };

    explicit DaemonLogger(QObject* parent = nullptr);
    ~DaemonLogger() override;

    /// 确保 LoggerDll 已初始化（由 main 先调用 Logger_BootstrapFromAppDir 时可跳过失败）
    bool initialize();

    void log(LogLevel level, const QString& message);
    void debug(const QString& message);
    void info(const QString& message);
    void warning(const QString& message);
    void error(const QString& message);
    void critical(const QString& message);

    void setLogLevel(LogLevel level) { m_logLevel = level; }

private:
    QMutex m_mutex;
    LogLevel m_logLevel;
    bool m_initialized;
};

#endif // DAEMON_LOGGER_H
