#include "DaemonLogger.h"
#include "LoggerDll.h"

#include <QByteArray>

namespace {
int levelToLogger(DaemonLogger::LogLevel level)
{
    switch (level) {
    case DaemonLogger::Debug:
        return LOGGER_LEVEL_DEBUG;
    case DaemonLogger::Info:
        return LOGGER_LEVEL_INFO;
    case DaemonLogger::Warning:
        return LOGGER_LEVEL_WARN;
    case DaemonLogger::Error:
        return LOGGER_LEVEL_ERROR;
    case DaemonLogger::Critical:
        return LOGGER_LEVEL_FATAL;
    default:
        return LOGGER_LEVEL_INFO;
    }
}
} // namespace

DaemonLogger::DaemonLogger(QObject* parent)
    : QObject(parent)
    , m_logLevel(Info)
    , m_initialized(false)
{
}

DaemonLogger::~DaemonLogger() = default;

bool DaemonLogger::initialize()
{
    if (m_initialized)
        return true;

    int r = Logger_BootstrapFromAppDir();
    if (r != LOGGER_OK) {
        return false;
    }
    m_initialized = true;
    Logger_Info("daemon", "%s", "Daemon logger initialized (LoggerDll)");
    return true;
}

void DaemonLogger::log(LogLevel level, const QString& message)
{
    if (level < m_logLevel)
        return;

    QMutexLocker locker(&m_mutex);
    QByteArray utf8 = message.toUtf8();
    const char* text = utf8.constData();
    const int lv = levelToLogger(level);
    Logger_Log(lv, "daemon", "%s", text);
}

void DaemonLogger::debug(const QString& message)
{
    log(Debug, message);
}

void DaemonLogger::info(const QString& message)
{
    log(Info, message);
}

void DaemonLogger::warning(const QString& message)
{
    log(Warning, message);
}

void DaemonLogger::error(const QString& message)
{
    log(Error, message);
}

void DaemonLogger::critical(const QString& message)
{
    log(Critical, message);
}
