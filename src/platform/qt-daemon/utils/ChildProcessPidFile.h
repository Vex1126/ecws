#ifndef CHILD_PROCESS_PID_FILE_H
#define CHILD_PROCESS_PID_FILE_H

#include <QString>

/**
 * @brief 子进程 PID 文件
 * 子进程启动时写入 PID，daemon 通过读取该文件发现子进程
 */
class ChildProcessPidFile
{
public:
    static QString pidFilePath(const QString& processName);
    static bool writePid(const QString& processName, qint64 pid);
    static void removePid(const QString& processName);
    static qint64 readPid(const QString& processName);
};

#endif // CHILD_PROCESS_PID_FILE_H
