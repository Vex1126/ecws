#pragma once

#include "qtbase_export.h"
#include <QObject>

/**
 * @brief 供 qt-base Main 在退出前通过本地 IPC 通知 host-daemon 执行全量关闭。
 * 协议与 qt_commons/qt-daemon/ipc/IPCClient 一致（与 DaemonIpcServer 配对）。
 * 由 ChildProcessRunner 注入 QML 上下文属性（如 daemonShell）。
 */
class QT_BASE_EXPORT DaemonShutdownIpc : public QObject
{
    Q_OBJECT

public:
    explicit DaemonShutdownIpc(QObject *parent = nullptr);

    /// 连接 daemon 套接字并发送 shutdown 控制命令；短连接。
    Q_INVOKABLE bool requestFullShutdown();
    /// 打开进程管理窗口（daemon-master 的 ConnectionStatus 窗口）。
    Q_INVOKABLE bool showProcessManagerWindow();
    /// 打开设备联通窗口（device-host 子进程窗口）。
    Q_INVOKABLE bool showDeviceConnectionWindow();
    /// 打开数据进程窗口（data-host 子进程窗口）。
    Q_INVOKABLE bool showDataProcessWindow();
};
