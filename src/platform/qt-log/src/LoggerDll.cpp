/**
 * @file LoggerDll.cpp
 * @brief 工业级质谱仪上位机日志 DLL - C++ 实现
 * @details 线程安全单例、异步写入、结构化日志、滚动、MD5、配置化
 */

#include "LoggerDll.h"
#include "LoggerImpl.h"
#include <QtCore/QCoreApplication>
#include <QtCore/QTimer>
#include <QtCore/QThread>
#include <QtCore/QMutex>
#include <QtCore/QMutexLocker>
#include <QtCore/QQueue>
#include <QtCore/QFile>
#include <QtCore/QFileDevice>
#include <QtCore/QDir>
#include <QtCore/QRegularExpression>
#include <QtCore/QStandardPaths>
#include <QtCore/QSettings>
#include <QtCore/QDateTime>
#include <QtCore/QCryptographicHash>
#include <QtCore/QSettings>

#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>

/* ========== 内部常量（可被配置覆盖） ========== */
static constexpr int DEFAULT_QUEUE_MAX = 10000;
static constexpr qint64 DEFAULT_MAX_FILE_SIZE = 100 * 1024 * 1024;  /* 100MB */
static constexpr int DEFAULT_MAX_FILE_COUNT = 20;
static constexpr int DEFAULT_FLUSH_INTERVAL_MS = 100;

/* ========== 配置加载 ========== */
bool LoggerImpl::loadConfig(const char* configPath) {
    ensureCoreApp();  /* 确保 QCoreApplication 存在，供 applicationDirPath 等 */
    QString path;
    if (configPath && configPath[0] != '\0') {
        path = QString::fromUtf8(configPath);
    } else {
        /* 默认配置文件路径：可执行文件同目录或当前工作目录 */
        path = QCoreApplication::applicationDirPath() + "/logger.conf";
        if (!QFile::exists(path)) {
            path = QDir::currentPath() + "/logger.conf";
        }
    }

    if (!QFile::exists(path)) {
        /* 无配置文件时使用默认值 */
        m_config.logDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
        if (m_config.logDir.isEmpty()) {
            m_config.logDir = QDir::currentPath() + "/logs";
        }
        m_config.logBaseName = "ecws";
        return true;
    }

    QSettings settings(path, QSettings::IniFormat);
    if (settings.status() != QSettings::NoError) {
        return false;
    }

    settings.beginGroup("Logger");
    m_config.logDir = settings.value("logDir").toString();
    if (m_config.logDir.isEmpty()) {
        m_config.logDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
        if (m_config.logDir.isEmpty()) {
            m_config.logDir = QDir::currentPath() + "/logs";
        }
    }
    m_config.logBaseName = settings.value("logBaseName", "ecws").toString();
    m_config.maxFileSize = settings.value("maxFileSize", (qint64)DEFAULT_MAX_FILE_SIZE).toLongLong();
    m_config.maxFileCount = settings.value("maxFileCount", DEFAULT_MAX_FILE_COUNT).toInt();
    m_config.queueMax = settings.value("queueSize", DEFAULT_QUEUE_MAX).toInt();
    m_config.flushIntervalMs = settings.value("flushIntervalMs", DEFAULT_FLUSH_INTERVAL_MS).toInt();
    m_config.enableMd5 = settings.value("enableMd5", true).toBool();
    m_config.enableReadOnly = settings.value("enableReadOnly", true).toBool();
    settings.endGroup();

    /* 约束：队列最大 10000，单文件 100MB，保留 20 个 */
    m_config.queueMax = qBound(100, m_config.queueMax, 10000);
    m_config.maxFileSize = qBound(1024 * 1024LL, m_config.maxFileSize, 100LL * 1024 * 1024);
    m_config.maxFileCount = qBound(5, m_config.maxFileCount, 50);

    return true;
}

void LoggerImpl::ensureCoreApp() {
    /* 仅当宿主程序无 Qt 时创建 QCoreApplication（禁止 QApplication） */
    if (!QCoreApplication::instance()) {
        static int argc = 0;
        static char* argv[] = { nullptr };
        new QCoreApplication(argc, argv);
    }
}

LoggerImpl::LoggerImpl(const LoggerConfig& config)
    : m_config(config)
{
}

bool LoggerImpl::init() {
    if (m_initialized.exchange(true)) {
        return true;
    }

    ensureCoreApp();

    /* 创建 Worker 线程并启动事件循环 */
    m_workerThread = new QThread(this);
    m_flushTimer = new QTimer(this);
    m_flushTimer->setSingleShot(false);
    m_flushTimer->moveToThread(m_workerThread);

    connect(m_workerThread, &QThread::started, this, [this]() {
        /* 在 Worker 线程内启动 QTimer */
        connect(m_flushTimer, &QTimer::timeout, this, &LoggerImpl::processQueue, Qt::DirectConnection);
        m_flushTimer->start(m_config.flushIntervalMs);
    }, Qt::QueuedConnection);

    moveToThread(m_workerThread);
    m_workerThread->start();

    /* 确保日志目录存在 */
    QDir dir(m_config.logDir);
    if (!dir.exists()) {
        if (!dir.mkpath(".")) {
            return false;
        }
    }

    return true;
}

LoggerImpl::~LoggerImpl() {
    shutdown();
}

void LoggerImpl::shutdown() {
    if (!m_initialized.load() || m_shuttingDown.exchange(true)) {
        return;
    }

    /* 停止定时器，刷盘 */
    if (m_flushTimer) {
        QMetaObject::invokeMethod(m_flushTimer, "stop", Qt::QueuedConnection);
        QMetaObject::invokeMethod(this, "flush", Qt::BlockingQueuedConnection);
    }

    if (m_workerThread && m_workerThread->isRunning()) {
        /* 在 Worker 线程内关闭文件（因 m_currentFile 归属该线程） */
        QMetaObject::invokeMethod(this, "closeCurrentFile", Qt::BlockingQueuedConnection);
        m_workerThread->quit();
        m_workerThread->wait(3000);
    } else {
        closeCurrentFile();
    }
}

QString LoggerImpl::hashThreadId(Qt::HANDLE tid) {
    return QString::number(reinterpret_cast<quintptr>(tid), 16);
}

QString LoggerImpl::getLevelName(int level) const {
    switch (level) {
        case LOGGER_LEVEL_FATAL: return "FATAL";
        case LOGGER_LEVEL_ERROR: return "ERROR";
        case LOGGER_LEVEL_WARN:  return "WARN";
        case LOGGER_LEVEL_INFO:  return "INFO";
        case LOGGER_LEVEL_DEBUG: return "DEBUG";
        case LOGGER_LEVEL_TRACE: return "TRACE";
        default: return "Unknown";
    }
}

void LoggerImpl::rotateIfNeeded() {
    if (m_currentSize >= m_config.maxFileSize) {
        closeCurrentFile();
    }

    /* 按数量清理：保留最近 maxFileCount 个 */
    QDir dir(m_config.logDir);
    QStringList filters;
    filters << m_config.logBaseName + "*.log";
    QFileInfoList files = dir.entryInfoList(filters, QDir::Files, QDir::Time);
    while (files.size() >= m_config.maxFileCount) {
        QFileInfo oldest = files.takeLast();
        QFile::remove(oldest.absoluteFilePath());
        QFile::remove(oldest.absoluteFilePath() + ".md5");
    }
}

void LoggerImpl::closeCurrentFile() {
    if (!m_currentFile.isOpen()) {
        return;
    }

    m_currentFile.flush();
    m_currentFile.close();

    QString path = m_currentFilePath;
    m_currentFilePath.clear();
    m_currentSize = 0;

    /* MD5 校验：写入 .md5 文件 */
    if (m_config.enableMd5 && QFile::exists(path)) {
        QFile f(path);
        if (f.open(QFile::ReadOnly)) {
            QCryptographicHash hash(QCryptographicHash::Md5);
            if (hash.addData(&f)) {
                QFile md5File(path + ".md5");
                if (md5File.open(QFile::WriteOnly | QFile::Text)) {
                    md5File.write(hash.result().toHex() + '\n');
                    md5File.close();
                }
            }
            f.close();
        }
    }

    /* 权限降级：设为只读 */
    if (m_config.enableReadOnly && QFile::exists(path)) {
        QFile::setPermissions(path, QFileDevice::ReadOwner | QFileDevice::ReadUser | QFileDevice::ReadGroup);
        if (QFile::exists(path + ".md5")) {
            QFile::setPermissions(path + ".md5", QFileDevice::ReadOwner | QFileDevice::ReadUser | QFileDevice::ReadGroup);
        }
    }
}

void LoggerImpl::processQueue() {
    QVector<LogEntry> batch;
    {
        QMutexLocker lock(&m_queueMutex);
        while (!m_queue.isEmpty()) {
            batch.append(m_queue.dequeue());
        }
    }

    for (const LogEntry& e : batch) {
        /* 滚动检查 */
        rotateIfNeeded();

        /* 打开或创建当前日志文件 */
        if (!m_currentFile.isOpen()) {
            QString fileName = m_config.logBaseName + "_" +
                QDateTime::currentDateTime().toString("yyyyMMdd_HHmmss") + ".log";
            m_currentFilePath = m_config.logDir + QDir::separator() + fileName;
            m_currentFile.setFileName(m_currentFilePath);
            if (m_currentFile.open(QFile::WriteOnly | QFile::Append | QFile::Text)) {
                m_currentSize = m_currentFile.size();
            }
        }

        if (!m_currentFile.isOpen()) {
            continue;
        }

        /* 结构化日志格式：[timestamp][threadId][userId][level][module] message */
        QString line = QString("[%1][%2][%3][%4][%5] %6\n")
            .arg(e.timestamp.toString("yyyy-MM-dd HH:mm:ss.zzz"))
            .arg(hashThreadId(e.threadId))
            .arg(e.userId.isEmpty() ? "system" : e.userId)
            .arg(getLevelName(e.level))
            .arg(e.module.isEmpty() ? QStringLiteral("-") : e.module)
            .arg(e.message);

        QByteArray utf8 = line.toUtf8();
        if (m_currentFile.write(utf8) > 0) {
            m_currentSize += utf8.size();
        }
    }

    if (!batch.isEmpty() && m_currentFile.isOpen()) {
        m_currentFile.flush();
    }
}

int LoggerImpl::enqueue(int level, const char* userId, const char* module, const char* fmt, va_list args) {
    if (m_shuttingDown.load()) {
        return LOGGER_ERR_NOT_INIT;
    }

    char buffer[4096];
    int len = vsnprintf(buffer, sizeof(buffer), fmt, args);
    if (len < 0 || len >= (int)sizeof(buffer)) {
        return LOGGER_ERR_PARAM;
    }

    LogEntry entry;
    entry.level = level;
    entry.userId = userId ? QString::fromUtf8(userId) : QString();
    entry.module = module ? QString::fromUtf8(module) : QString();
    entry.message = QString::fromUtf8(buffer);
    entry.timestamp = QDateTime::currentDateTime();
    entry.threadId = QThread::currentThreadId();

    QMutexLocker lock(&m_queueMutex);
    if (m_queue.size() >= m_config.queueMax) {
        return LOGGER_ERR_QUEUE_FULL;
    }
    m_queue.enqueue(entry);
    return LOGGER_OK;
}

void LoggerImpl::flush() {
    processQueue();
}

void LoggerImpl::applyLogDirectory(const QString& path)
{
    QString clean = QDir::cleanPath(path);
    if (clean.isEmpty())
        return;
    if (!QDir().mkpath(clean))
        return;
    flush();
    closeCurrentFile();
    m_config.logDir = clean;
}

void LoggerImpl::applyLogBaseName(const QString& baseName)
{
    QString clean = baseName.trimmed();
    clean.replace(QRegularExpression(QStringLiteral("[^A-Za-z0-9._-]+")), QStringLiteral("_"));
    clean.replace(QRegularExpression(QStringLiteral("_+")), QStringLiteral("_"));
    while (clean.startsWith(QLatin1Char('.')) || clean.startsWith(QLatin1Char('_')))
        clean.remove(0, 1);
    while (clean.endsWith(QLatin1Char('.')) || clean.endsWith(QLatin1Char('_')))
        clean.chop(1);
    if (clean.isEmpty() || clean == m_config.logBaseName)
        return;

    flush();
    closeCurrentFile();
    m_config.logBaseName = clean;
}

QString LoggerImpl::logDirectory() const
{
    return m_config.logDir;
}

void LoggerImpl::persistLogDirectoryToConfigFile()
{
    if (m_config.logDir.isEmpty())
        return;
    ensureCoreApp();
    const QString cfgDir = QCoreApplication::applicationDirPath() + QStringLiteral("/config");
    QDir().mkpath(cfgDir);
    const QString cfgPath = cfgDir + QStringLiteral("/logger.conf");
    QSettings settings(cfgPath, QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("Logger"));
    settings.setValue(QStringLiteral("logDir"), m_config.logDir);
    settings.endGroup();
    settings.sync();
}

/* ========== 单例与 C 接口 ========== */
static QMutex s_instanceMutex;
static LoggerImpl* s_instance = nullptr;
static bool s_atexitRegistered = false;

static void loggerAtexitFlush() {
    if (s_instance) {
        s_instance->flush();
    }
}

extern "C" {

LOGGERDLL_EXPORT int Logger_Init(const char* configPath) {
    try {
        QMutexLocker lock(&s_instanceMutex);
        if (s_instance) {
            return LOGGER_ERR_ALREADY_INIT;
        }

        LoggerImpl* impl = new LoggerImpl(LoggerConfig());
        if (!impl->loadConfig(configPath)) {
            delete impl;
            return LOGGER_ERR_CONFIG;
        }
        if (!impl->init()) {
            delete impl;
            return LOGGER_ERR_INIT;
        }

        s_instance = impl;

        /* 程序退出时刷盘 */
        if (!s_atexitRegistered) {
            atexit(loggerAtexitFlush);
            s_atexitRegistered = true;
        }

        return LOGGER_OK;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_Release(void) {
    try {
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance) {
            return LOGGER_OK;
        }
        s_instance->shutdown();
        delete s_instance;
        s_instance = nullptr;
        return LOGGER_OK;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_Flush(void) {
    try {
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance) {
            return LOGGER_ERR_NOT_INIT;
        }
        /* 跨线程调用 flush：同线程直接调用，否则 BlockingQueuedConnection 避免死锁 */
        if (QThread::currentThread() == s_instance->thread()) {
            s_instance->flush();
        } else {
            QMetaObject::invokeMethod(s_instance, "flush", Qt::BlockingQueuedConnection);
        }
        return LOGGER_OK;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_SetLogDirectory(const char* utf8Path)
{
    try {
        if (!utf8Path || utf8Path[0] == '\0')
            return LOGGER_ERR_PARAM;
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance)
            return LOGGER_ERR_NOT_INIT;
        const QString pathClean = QDir::cleanPath(QString::fromUtf8(utf8Path));
        if (pathClean.isEmpty())
            return LOGGER_ERR_PARAM;
        const bool ok = QMetaObject::invokeMethod(
            s_instance,
            "applyLogDirectory",
            Qt::BlockingQueuedConnection,
            Q_ARG(QString, pathClean));
        return ok ? LOGGER_OK : LOGGER_ERR_INTERNAL;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_GetLogDirectory(char* outBuf, size_t outBufSize)
{
    if (!outBuf || outBufSize < 2)
        return LOGGER_ERR_PARAM;
    outBuf[0] = '\0';
    try {
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance)
            return LOGGER_ERR_NOT_INIT;
        QString dir;
        if (!QMetaObject::invokeMethod(
                s_instance,
                "logDirectory",
                Qt::BlockingQueuedConnection,
                Q_RETURN_ARG(QString, dir))) {
            return LOGGER_ERR_INTERNAL;
        }
        const QByteArray utf8 = dir.toUtf8();
        if (utf8.size() + 1 > static_cast<int>(outBufSize))
            return LOGGER_ERR_PARAM;
        memcpy(outBuf, utf8.constData(), static_cast<size_t>(utf8.size() + 1));
        return LOGGER_OK;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_PersistLogDirectoryToConfigFile(void)
{
    try {
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance)
            return LOGGER_ERR_NOT_INIT;
        const bool ok = QMetaObject::invokeMethod(
            s_instance,
            "persistLogDirectoryToConfigFile",
            Qt::BlockingQueuedConnection);
        return ok ? LOGGER_OK : LOGGER_ERR_INTERNAL;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_SetLogBaseName(const char* utf8BaseName)
{
    try {
        if (!utf8BaseName || utf8BaseName[0] == '\0')
            return LOGGER_ERR_PARAM;
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance)
            return LOGGER_ERR_NOT_INIT;
        const QString baseName = QString::fromUtf8(utf8BaseName);
        if (baseName.trimmed().isEmpty())
            return LOGGER_ERR_PARAM;
        const bool ok = QMetaObject::invokeMethod(
            s_instance,
            "applyLogBaseName",
            Qt::BlockingQueuedConnection,
            Q_ARG(QString, baseName));
        return ok ? LOGGER_OK : LOGGER_ERR_INTERNAL;
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

static int loggerLogVa(int level, const char* userId, const char* module, const char* fmt, va_list args) {
    try {
        QMutexLocker lock(&s_instanceMutex);
        if (!s_instance) {
            return LOGGER_ERR_NOT_INIT;
        }
        return s_instance->enqueue(level, userId, module, fmt, args);
    } catch (const std::exception&) {
        return LOGGER_ERR_INTERNAL;
    }
}

LOGGERDLL_EXPORT int Logger_Log(int level, const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(level, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_LogM(int level, const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(level, userId, module, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_Fatal(const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_FATAL, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_FatalM(const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_FATAL, userId, module, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_Error(const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_ERROR, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_ErrorM(const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_ERROR, userId, module, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_Warn(const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_WARN, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_WarnM(const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_WARN, userId, module, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_Info(const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_INFO, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_InfoM(const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_INFO, userId, module, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_Debug(const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_DEBUG, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_DebugM(const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_DEBUG, userId, module, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_Trace(const char* userId, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_TRACE, userId, nullptr, fmt, args);
    va_end(args);
    return ret;
}

LOGGERDLL_EXPORT int Logger_TraceM(const char* userId, const char* module, const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    int ret = loggerLogVa(LOGGER_LEVEL_TRACE, userId, module, fmt, args);
    va_end(args);
    return ret;
}

} /* extern "C" */
