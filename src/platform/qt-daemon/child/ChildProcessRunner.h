#ifndef CHILD_PROCESS_RUNNER_H
#define CHILD_PROCESS_RUNNER_H

#include <QObject>
#include <QString>
#include <QTimer>
#include <QString>
#include <memory>
#include "config/ProcessConfigDef.h"
#include "ipc/MessageDef.h"

/// 在子进程 main 中于 QGuiApplication 创建**之前**调用，才能捕获启动早期的 qWarning（如 moveToThread）。
void installDaemonChildQtMessageHandler(const QString& processName);
void uninstallDaemonChildQtMessageHandler();

class DaemonIpcClient;
class QQmlApplicationEngine;
class DatabaseManager;
class BrandConfig;
class AppI18nController;
class DaemonShutdownIpc;
class IdleSessionController;
class WorkbenchModuleHost;
class MenuCatalogModel;
class DataStoragePathChecker;
class HostSession;
class HelpPdfContext;
class BentchtopShellServices;

namespace ec_host::shell {
class EcHostShellBackends;
}

/**
 * @brief 子进程运行器
 * 由 daemon.exe --child=name 启动，连接 daemon 发送心跳，并按 parameter 加载子界面
 */
class ChildProcessRunner : public QObject
{
    Q_OBJECT

public:
    explicit ChildProcessRunner(const QString& processName, const ProcessConfigDef& config, QObject* parent = nullptr);
    ~ChildProcessRunner();

    bool start();
    void stop();

signals:
    void finished();

private slots:
    void onConnected();
    void onDisconnected();
    void sendHeartbeat();
    void onDaemonIpcMessage(const IPCMessage& message);

private:
    void registerWithDaemon();
    bool bootstrapUi();
    bool startQmlShell(const QString& param);

    QString m_processName;
    ProcessConfigDef m_config;
    DaemonIpcClient* m_ipcClient;
    QTimer* m_heartbeatTimer;
    QQmlApplicationEngine* m_qmlEngine = nullptr;
    std::unique_ptr<DatabaseManager> m_qtBaseDb;
    std::unique_ptr<BrandConfig> m_qtBaseBrand;
    std::unique_ptr<IdleSessionController> m_idleSession;
    std::unique_ptr<WorkbenchModuleHost> m_workbenchPlugins;
    std::unique_ptr<MenuCatalogModel> m_menuCatalog;
    std::unique_ptr<DataStoragePathChecker> m_dataStoragePathCheck;
    std::unique_ptr<HostSession> m_hostSession;
    std::unique_ptr<HelpPdfContext> m_helpPdfContext;
    std::unique_ptr<BentchtopShellServices> m_bentchtopServices;
    std::unique_ptr<ec_host::shell::EcHostShellBackends> m_shellBackends;
    AppI18nController* m_appI18n = nullptr;
    DaemonShutdownIpc* m_daemonShutdown = nullptr;
};

#endif // CHILD_PROCESS_RUNNER_H
