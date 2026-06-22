#ifndef DAEMON_IDENTITY_LOADER_H
#define DAEMON_IDENTITY_LOADER_H

#include <QString>

/**
 * @brief 守护进程运行时标识（supervisor.json identity 段；缺省保持历史默认值）
 */
struct DaemonIdentity
{
    QString executableBasename; ///< 可执行文件主名（不含 .exe），默认 ecws-daemon
    QString lockFileBasename;   ///< 单实例锁文件名，默认 ecws_daemon.lock
    QString ipcServerName;      ///< QLocalServer 名，默认 ecws_daemon
};

/**
 * @brief 从 config/daemon/supervisor.json（及可选 brand-config.json）加载 identity
 */
class DaemonIdentityLoader
{
public:
    static DaemonIdentity defaults();
    /// @param configDir 通常为 applicationDirPath()/config/daemon；空则自动解析
    static DaemonIdentity load(const QString& configDir = QString());
    static DaemonIdentity loadFromAppDir();
    /// 从 processes.json 按 processRole 解析进程名（如 daemon-self-master → ecws-master）
    static QString processNameForRole(const QString& processRole, const QString& configDir = QString());
};

#endif // DAEMON_IDENTITY_LOADER_H
