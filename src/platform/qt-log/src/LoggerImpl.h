/**
 * @file LoggerImpl.h
 * @brief 日志实现类声明（内部使用，供 MOC 处理）
 */

#ifndef LOGGERIMPL_H
#define LOGGERIMPL_H

#include <QtCore/QObject>
#include <QtCore/QTimer>
#include <QtCore/QThread>
#include <QtCore/QMutex>
#include <QtCore/QQueue>
#include <QtCore/QFile>
#include <QtCore/QString>
#include <QtCore/QDateTime>
#include <QtCore/QVector>

#include <cstdarg>
#include <atomic>

struct LogEntry {
    int level;
    QString userId;
    QString module;
    QString message;
    QDateTime timestamp;
    Qt::HANDLE threadId;
};

struct LoggerConfig {
    QString logDir;
    QString logBaseName;
    qint64 maxFileSize = 100 * 1024 * 1024;
    int maxFileCount = 20;
    int queueMax = 10000;
    int flushIntervalMs = 100;
    bool enableMd5 = true;
    bool enableReadOnly = true;
};

class LoggerImpl : public QObject {
    Q_OBJECT
public:
    explicit LoggerImpl(const LoggerConfig& config);
    ~LoggerImpl();

    bool init();
    void shutdown();
    bool loadConfig(const char* configPath);
    int enqueue(int level, const char* userId, const char* module, const char* fmt, va_list args);

public slots:
    void flush();
    void applyLogDirectory(const QString& path);
    void applyLogBaseName(const QString& baseName);
    QString logDirectory() const;
    void persistLogDirectoryToConfigFile();

private Q_SLOTS:
    void processQueue();

private:
    void ensureCoreApp();
    void rotateIfNeeded();
    Q_INVOKABLE void closeCurrentFile();
    QString getLevelName(int level) const;
    static QString hashThreadId(Qt::HANDLE tid);

    LoggerConfig m_config;
    QQueue<LogEntry> m_queue;
    QMutex m_queueMutex;
    QTimer* m_flushTimer = nullptr;
    QThread* m_workerThread = nullptr;

    QFile m_currentFile;
    qint64 m_currentSize = 0;
    QString m_currentFilePath;
    std::atomic<bool> m_initialized{false};
    std::atomic<bool> m_shuttingDown{false};
};

#endif /* LOGGERIMPL_H */
