#include "ProcessMonitor.h"
#include "LoggerDll.h"
#include <cstdio>
#ifdef Q_OS_WIN
#include <windows.h>
#include <tlhelp32.h>

/** OpenProcess 失败时，用进程列表二次确认 PID 是否仍存在，避免 err=87 等误判触发误重启 */
static bool winProcessIdStillListed(DWORD pid)
{
    if (pid == 0)
        return false;
    const HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snap == INVALID_HANDLE_VALUE)
        return false;
    PROCESSENTRY32W pe{};
    pe.dwSize = sizeof(pe);
    if (!Process32FirstW(snap, &pe)) {
        CloseHandle(snap);
        return false;
    }
    do {
        if (pe.th32ProcessID == pid) {
            CloseHandle(snap);
            return true;
        }
    } while (Process32NextW(snap, &pe));
    CloseHandle(snap);
    return false;
}

/** 与 Vista+ 兼容：LIMITED 比 QUERY_INFORMATION 更少被拒（调试子进程、完整性级别等） */
static HANDLE openProcessQueryLimited(DWORD pid)
{
    HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE, FALSE, pid);
    if (h)
        return h;
    return OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
}

/** 从已结束进程读取退出码，并映射为 QProcess::ExitStatus（避免把 main 里 return -1 误判为“崩溃”） */
static void windowsExitCodeToQt(DWORD ec, int& outCode, QProcess::ExitStatus& outStatus)
{
    outCode = static_cast<int>(ec);
    // 0xFFFFFFFF 常为 MinGW/MSVC 下 return -1，属正常失败退出
    if (ec == 0xFFFFFFFFu) {
        outStatus = QProcess::NormalExit;
        return;
    }
    // 典型 NTSTATUS 范围（未处理异常、栈缓冲溢出等）
    if (ec >= 0xC0000000u && ec <= 0xCFFFFFFFu)
        outStatus = QProcess::CrashExit;
    else
        outStatus = QProcess::NormalExit;
}
#else
#include <signal.h>
#include <unistd.h>
#endif

ProcessMonitor::ProcessMonitor(QObject* parent)
    : QObject(parent)
    , m_pidCheckTimer(new QTimer(this))
{
    // 每2秒检查一次通过PID注册的进程状态
    m_pidCheckTimer->setInterval(2000);
    connect(m_pidCheckTimer, &QTimer::timeout, this, &ProcessMonitor::checkPidProcesses);
    m_pidCheckTimer->start();
}

ProcessMonitor::~ProcessMonitor()
{
}

void ProcessMonitor::registerProcess(const QString& name, QProcess* process)
{
    if (!process) {
        return;
    }

    ProcessInfo info;
    info.name = name;
    info.pid = process->processId();
    info.state = process->state();
    info.startTime = QDateTime::currentDateTime();
    info.lastUpdateTime = QDateTime::currentDateTime();

    m_processes[name] = info;
    m_processToName[process] = name;

    connect(process, &QProcess::stateChanged,
            this, &ProcessMonitor::onProcessStateChanged);
    connect(process, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, &ProcessMonitor::onProcessFinished);

    Logger_InfoM("system", "ProcessMonitor", "Registered process: %s PID: %lld", qPrintable(name), static_cast<long long>(info.pid));
}

void ProcessMonitor::unregisterProcess(const QString& name)
{
    if (!m_processes.contains(name)) {
        return;
    }

    m_processes.remove(name);
    // 清理processToName映射
    auto it = m_processToName.begin();
    while (it != m_processToName.end()) {
        if (it.value() == name) {
            m_processToName.erase(it);
            break;
        }
        ++it;
    }

    Logger_InfoM("system", "ProcessMonitor", "Unregistered process: %s", qPrintable(name));
}

void ProcessMonitor::registerProcessByPid(const QString& name, qint64 pid)
{
    if (pid <= 0) {
        return;
    }

    ProcessInfo info;
    info.name = name;
    info.pid = pid;
    info.state = QProcess::Running;  // 假设进程正在运行
    info.startTime = QDateTime::currentDateTime();
    info.lastUpdateTime = QDateTime::currentDateTime();

    m_processes[name] = info;

    Logger_InfoM("system", "ProcessMonitor", "Registered process by PID: %s PID: %lld", qPrintable(name), static_cast<long long>(pid));
}

void ProcessMonitor::checkPidProcesses()
{
    // 检查所有通过PID注册的进程（即没有关联QProcess的进程）
    QStringList pidProcesses;
    for (auto it = m_processes.begin(); it != m_processes.end(); ++it) {
        // 如果这个进程名不在m_processToName中，说明它是通过PID注册的
        bool foundInQProcessMap = false;
        for (auto qpIt = m_processToName.begin(); qpIt != m_processToName.end(); ++qpIt) {
            if (qpIt.value() == it.key()) {
                foundInQProcessMap = true;
                break;
            }
        }
        if (!foundInQProcessMap) {
            pidProcesses.append(it.key());
        }
    }

    // 检查这些进程是否还在运行
    for (const QString& name : pidProcesses) {
        if (!m_processes.contains(name)) {
            continue;
        }
        
        qint64 pid = m_processes[name].pid;
        bool isRunning = isProcessRunningByPid(pid);

        if (!isRunning && m_processes[name].state != QProcess::NotRunning) {
#ifdef Q_OS_WIN
            /* 与 isProcessRunningByPid 之间可能存在竞态；发出 processExited 前再确认 PID 是否仍在系统进程表中 */
            if (winProcessIdStillListed(static_cast<DWORD>(pid))) {
                m_processes[name].state = QProcess::Running;
                m_processes[name].lastUpdateTime = QDateTime::currentDateTime();
                fprintf(stderr,
                        "[DAEMON] ProcessMonitor: %s PID %lld: monitor thought dead but PID still in snapshot — keep running, skip exit\n",
                        name.toLocal8Bit().constData(), static_cast<long long>(pid));
                fflush(stderr);
                continue;
            }
#endif
            int exitCode = -1;
            QProcess::ExitStatus exitStat = QProcess::CrashExit;
#ifdef Q_OS_WIN
            HANDLE hProcess = openProcessQueryLimited(static_cast<DWORD>(pid));
            if (hProcess != NULL) {
                DWORD ec = 0;
                if (GetExitCodeProcess(hProcess, &ec)) {
                    if (ec == STILL_ACTIVE) {
                        /* 与 isProcessRunningByPid 竞态：仍视为运行中 */
                        CloseHandle(hProcess);
                        continue;
                    }
                    windowsExitCodeToQt(ec, exitCode, exitStat);
                }
                CloseHandle(hProcess);
            } else {
                const DWORD openErr = GetLastError();
                /* OpenProcess 失败时再次检查快照，避免与进程退出瞬间/权限窗口的竞态导致误判 */
                if (winProcessIdStillListed(static_cast<DWORD>(pid))) {
                    m_processes[name].state = QProcess::Running;
                    m_processes[name].lastUpdateTime = QDateTime::currentDateTime();
                    fprintf(stderr,
                            "[DAEMON] ProcessMonitor: %s PID %lld OpenProcess err=%lu but still in snapshot — keep running\n",
                            name.toLocal8Bit().constData(),
                            static_cast<long long>(pid),
                            static_cast<unsigned long>(openErr));
                    fflush(stderr);
                    continue;
                }
                /* err=87：PID 已无效（常发生在进程刚结束、句柄窗口极短），无法读退出码，勿标 Crash */
                if (openErr == ERROR_INVALID_PARAMETER) {
                    exitStat = QProcess::NormalExit;
                    fprintf(stderr,
                            "[DAEMON] ProcessMonitor: %s PID %lld ended (OpenProcess err=87 ERROR_INVALID_PARAMETER, "
                            "exit code unknown, treat as Normal — often PID already gone or handle race)\n",
                            name.toLocal8Bit().constData(), static_cast<long long>(pid));
                } else {
                    fprintf(stderr, "[DAEMON] ProcessMonitor: %s PID %lld exited (OpenProcess failed, err=%lu, exit code unknown)\n",
                            name.toLocal8Bit().constData(), static_cast<long long>(pid),
                            static_cast<unsigned long>(openErr));
                }
                fflush(stderr);
            }
#endif
            m_processes[name].state = QProcess::NotRunning;
            m_processes[name].exitCode = exitCode;
            m_processes[name].exitStatus = exitStat;
            m_processes[name].lastUpdateTime = QDateTime::currentDateTime();

            Logger_InfoM("system", "ProcessMonitor", "[DAEMON] ProcessMonitor: Process %s (PID: %lld) has exited code=%d",
                          qPrintable(name), static_cast<long long>(pid), exitCode);
            fprintf(stderr, "[DAEMON] ProcessMonitor: Process %s (PID: %lld) exited exitCode=%d exitStatus=%s\n",
                    name.toLocal8Bit().constData(), static_cast<long long>(pid), exitCode,
                    exitStat == QProcess::CrashExit ? "Crash" : "Normal");
            fflush(stderr);
            emit processExited(name, exitCode, exitStat);
        } else if (isRunning && m_processes[name].state != QProcess::Running) {
            // 进程状态更新为运行中
            m_processes[name].state = QProcess::Running;
            m_processes[name].lastUpdateTime = QDateTime::currentDateTime();
            emit processStateChanged(name, QProcess::Running);
        }
    }
}

bool ProcessMonitor::isProcessRunningByPid(qint64 pid) const
{
    if (pid <= 0) {
        return false;
    }
#ifdef Q_OS_WIN
    HANDLE hProcess = openProcessQueryLimited(static_cast<DWORD>(pid));
    if (hProcess == NULL) {
        const DWORD err = GetLastError();
        /* 拒绝访问时不假定“已退出”，否则会误触发重启 */
        if (err == ERROR_ACCESS_DENIED) {
            fprintf(stderr, "[DAEMON] ProcessMonitor: OpenProcess QUERY_LIMITED denied for PID %lld (assume running)\n",
                    static_cast<long long>(pid));
            fflush(stderr);
            return true;
        }
        /*
         * OpenProcess 仍可能因 err=87(ERROR_INVALID_PARAMETER) 等失败，但子进程实际仍在运行
         * （调试器附加、完整性级别、竞态等）。原先此处直接 return false 会导致误报退出并反复 restart。
         */
        if (winProcessIdStillListed(static_cast<DWORD>(pid))) {
            fprintf(stderr,
                    "[DAEMON] ProcessMonitor: OpenProcess failed for PID %lld (err=%lu), PID still in snapshot — assume running\n",
                    static_cast<long long>(pid), static_cast<unsigned long>(err));
            fflush(stderr);
            return true;
        }
        return false;
    }
    DWORD exitCode = 0;
    bool isRunning = false;
    if (GetExitCodeProcess(hProcess, &exitCode)) {
        isRunning = (exitCode == STILL_ACTIVE);
    }
    CloseHandle(hProcess);
    return isRunning;
#else
    // Linux/Mac: 使用 kill(pid, 0) 检查进程是否存在
    return (kill(static_cast<pid_t>(pid), 0) == 0);
#endif
}

ProcessMonitor::ProcessInfo ProcessMonitor::getProcessInfo(const QString& name) const
{
    if (m_processes.contains(name)) {
        return m_processes.value(name);
    }
    return ProcessInfo();
}

void ProcessMonitor::onProcessStateChanged(QProcess::ProcessState newState)
{
    QProcess* process = qobject_cast<QProcess*>(sender());
    if (!process || !m_processToName.contains(process)) {
        return;
    }

    QString name = m_processToName[process];
    if (m_processes.contains(name)) {
        m_processes[name].state = newState;
        m_processes[name].lastUpdateTime = QDateTime::currentDateTime();
        emit processStateChanged(name, newState);
    }
}

void ProcessMonitor::onProcessFinished(int exitCode, QProcess::ExitStatus exitStatus)
{
    Logger_InfoM("system", "ProcessMonitor", "[DAEMON] ProcessMonitor::onProcessFinished entry");
    fflush(stdout); fflush(stderr);
    QProcess* process = qobject_cast<QProcess*>(sender());
    if (!process || !m_processToName.contains(process)) {
        Logger_InfoM("system", "ProcessMonitor", "[DAEMON] ProcessMonitor::onProcessFinished early return (no process/name)");
        fflush(stdout); fflush(stderr);
        return;
    }

    QString name = m_processToName[process];
    Logger_InfoM("system", "ProcessMonitor", "[DAEMON] ProcessMonitor::onProcessFinished name=%s exitCode=%d exitStatus=%s",
        qPrintable(name), exitCode, exitStatus == QProcess::CrashExit ? "Crash" : "Normal");
    fflush(stdout); fflush(stderr);
    if (m_processes.contains(name)) {
        m_processes[name].exitCode = exitCode;
        m_processes[name].exitStatus = exitStatus;
        m_processes[name].state = QProcess::NotRunning;
        m_processes[name].lastUpdateTime = QDateTime::currentDateTime();
        Logger_InfoM("system", "ProcessMonitor", "[DAEMON] ProcessMonitor::onProcessFinished about to emit processExited %s", qPrintable(name));
        fflush(stdout); fflush(stderr);
        emit processExited(name, exitCode, exitStatus);
        Logger_InfoM("system", "ProcessMonitor", "[DAEMON] ProcessMonitor::onProcessFinished emit processExited done %s", qPrintable(name));
        fflush(stdout); fflush(stderr);
    }
}
