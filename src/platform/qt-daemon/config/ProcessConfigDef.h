#ifndef PROCESS_CONFIG_DEF_H
#define PROCESS_CONFIG_DEF_H

#include <QString>
#include <QStringList>

/**
 * @brief 进程配置（从 config/daemon/processes.json 加载）
 */
struct ProcessConfigDef
{
    QString name;              ///< 进程名（唯一标识，与 --child= 一致）
    int startupOrder = 0;      ///< 启动顺序（约定：daemon-self-master=0，daemon-self-slave=1，其余为业务子进程）
    bool enabled = true;       ///< 是否启用
    int startupDelayMs = 0;    ///< 启动延迟（毫秒）
    QString parameter;         ///< 业务参数（如子进程 QML 的 ModuleUri|根类型；与菜单显隐无关）
    bool windowVisible = true; ///< 子进程界面初始是否可见；优先于 parameter 内部显隐默认值
    QStringList dependsOn;     ///< 启动前需已运行的进程名（空=无依赖）
    QString processRole;       ///< 语义角色，如 primary（升主时补拉）；空=无特殊语义
    QStringList ipcAliases;    ///< 子进程注册时上报的备用名，用于归一化到 name
};

#endif // PROCESS_CONFIG_DEF_H
