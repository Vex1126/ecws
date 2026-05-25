#pragma once

#include "IEquipmentPlugin.h"
#include "architecture/ITransport.h"
#include "architecture/EquipmentRuntimeFactory.h"
#include "can/CANManager.h"
#include <QtCore/QObject>
#include <QtCore/QStringList>
#include <QtCore/QPluginLoader>
#include <memory>

namespace Ms {

/**
 * @brief 设备插件加载器
 * 读取配置文件中的接入列表，按顺序载入子模块 DLL
 */
class EquipmentPluginLoader : public QObject
{
    Q_OBJECT
public:
    explicit EquipmentPluginLoader(QObject *parent = nullptr);

    /// 从配置文件初始化：加载 CAN 配置并载入插件列表
    /// @param configPath 配置文件路径，如 "config/equipment.json"
    bool init(const QString &configPath);

    void shutdown();

    CANManager *canManager() const { return m_canManager; }
    ITransport *transport() const { return m_transport.get(); }
    const QList<IEquipmentPlugin *> &plugins() const { return m_plugins; }
    QString lastError() const { return m_lastError; }

    /// 是否在 init 成功后自动执行一次开机自检（见 equipment.json）
    bool powerOnSelfTestOnStartup() const { return m_powerOnSelfTestOnStartup; }

    /// 允许 plugins 为空（仅建立 CAN/TCP，用于 Workstation 联调无子插件）
    bool allowEmptyPlugins() const { return m_allowEmptyPlugins; }

    /// equipment.json `can.host`（TCP 客户端模式下的远端地址；与 pyWorkshop Workstation 的 `address` 参数对齐）
    QString tcpRemoteHost() const { return m_canTcpHost; }

    /// 关闭再打开底层 transport（断线重连 / 清单 C）
    bool reconnectTransport();

signals:
    void pluginLoaded(const QString &pluginId);
    void initFailed(const QString &error);

private:
    bool loadConfig(const QString &path);
    bool initCAN(int backendType, quint16 tcpPort);
    bool loadPlugins(const QStringList &pluginIds);
    QString resolvePluginPath(const QString &pluginId) const;

    CANManager *m_canManager = nullptr;
    std::unique_ptr<EquipmentRuntimeFactory> m_runtimeFactory;
    std::unique_ptr<ITransport> m_transport;
    QList<IEquipmentPlugin *> m_plugins;
    QList<QPluginLoader *> m_loaders;
    QStringList m_pluginOrder;
    int m_canBackendType = 0;
    quint16 m_canTcpPort = 4005;
    /// 非空时 TCP 客户端连接该主机（equipment.json can.host）
    QString m_canTcpHost;
    QString m_pluginSearchPath;
    QString m_lastError;
    bool m_powerOnSelfTestOnStartup = false;
    bool m_allowEmptyPlugins = false;
};

} // namespace Ms
