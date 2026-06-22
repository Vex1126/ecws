#ifndef PROCESS_LOCK_H
#define PROCESS_LOCK_H

#include <QObject>
#include <QString>

#ifdef Q_OS_WIN
#include <windows.h>
#else
#include <sys/file.h>
#include <unistd.h>
#include <fcntl.h>
#endif

/**
 * @brief 进程文件锁
 * 用于实现单实例守护进程（master/slave 模式）
 */
class ProcessLock : public QObject
{
    Q_OBJECT

public:
    explicit ProcessLock(const QString& lockPath, QObject* parent = nullptr);
    ~ProcessLock();

    bool tryLock();
    void releaseLock();
    bool isLocked() const { return m_locked; }

private:
    QString m_lockPath;
    bool m_locked;

#ifdef Q_OS_WIN
    HANDLE m_handle = INVALID_HANDLE_VALUE;
#else
    int m_fd = -1;
#endif
};

#endif // PROCESS_LOCK_H
