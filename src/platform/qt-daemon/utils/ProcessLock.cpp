#include "ProcessLock.h"
#include <QFile>
#include <QFileInfo>
#include <QDir>

ProcessLock::ProcessLock(const QString& lockPath, QObject* parent)
    : QObject(parent)
    , m_lockPath(lockPath)
    , m_locked(false)
{
#ifdef Q_OS_WIN
    m_handle = INVALID_HANDLE_VALUE;
#else
    m_fd = -1;
#endif
}

ProcessLock::~ProcessLock()
{
    releaseLock();
}

bool ProcessLock::tryLock()
{
    if (m_locked) {
        return true;
    }

#ifdef Q_OS_WIN
    QDir().mkpath(QFileInfo(m_lockPath).absolutePath());
    m_handle = CreateFileW(
        reinterpret_cast<const wchar_t*>(m_lockPath.utf16()),
        GENERIC_READ | GENERIC_WRITE,
        0,
        nullptr,
        OPEN_ALWAYS,
        FILE_ATTRIBUTE_NORMAL,
        nullptr
    );

    if (m_handle == INVALID_HANDLE_VALUE) {
        return false;
    }

    if (LockFile(m_handle, 0, 0, 1, 0) == 0) {
        CloseHandle(m_handle);
        m_handle = INVALID_HANDLE_VALUE;
        return false;
    }

    m_locked = true;
    return true;
#else
    QDir().mkpath(QFileInfo(m_lockPath).absolutePath());
    m_fd = open(m_lockPath.toLocal8Bit().constData(), O_RDWR | O_CREAT, 0644);
    if (m_fd < 0) {
        return false;
    }

    if (flock(m_fd, LOCK_EX | LOCK_NB) != 0) {
        close(m_fd);
        m_fd = -1;
        return false;
    }

    m_locked = true;
    return true;
#endif
}

void ProcessLock::releaseLock()
{
    if (!m_locked) {
        return;
    }

#ifdef Q_OS_WIN
    if (m_handle != INVALID_HANDLE_VALUE) {
        UnlockFile(m_handle, 0, 0, 1, 0);
        CloseHandle(m_handle);
        m_handle = INVALID_HANDLE_VALUE;
    }
#else
    if (m_fd >= 0) {
        flock(m_fd, LOCK_UN);
        close(m_fd);
        m_fd = -1;
    }
#endif

    m_locked = false;
}
