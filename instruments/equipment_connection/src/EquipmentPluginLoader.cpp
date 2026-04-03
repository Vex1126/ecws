#include "EquipmentPluginLoader.h"
#include <QtCore/QFile>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QJsonArray>
#include <QtCore/QDir>
#include <QtCore/QCoreApplication>
#include <QtCore/QDebug>
#include <memory>

namespace Ms {

EquipmentPluginLoader::EquipmentPluginLoader(QObject *parent)
    : QObject(parent)
{
    m_canManager = CANManager::instance();
    m_runtimeFactory = std::make_unique<EquipmentRuntimeFactory>(this);
}

bool EquipmentPluginLoader::init(const QString &configPath)
{
    m_lastError.clear();
    shutdown();

    if (!loadConfig(configPath)) {
        emit initFailed(m_lastError);
        return false;
    }

    if (!initCAN(m_canBackendType, m_canTcpPort)) {
        m_lastError = tr("通信初始化失败");
        emit initFailed(m_lastError);
        return false;
    }

    if (!loadPlugins(m_pluginOrder)) {
        emit initFailed(m_lastError);
        return false;
    }

    return true;
}

void EquipmentPluginLoader::shutdown()
{
    for (IEquipmentPlugin *p : m_plugins) {
        p->shutdown();
    }
    m_plugins.clear();

    for (QPluginLoader *loader : m_loaders) {
        loader->unload();
        delete loader;
    }
    m_loaders.clear();

    if (m_transport) {
        m_transport->close();
        m_transport.reset();
    }

    if (m_canManager)
        m_canManager->dispose();
}

bool EquipmentPluginLoader::loadConfig(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        m_lastError = tr("无法打开配置文件: %1").arg(path);
        return false;
    }

    QJsonParseError err;
    QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &err);
    file.close();

    if (doc.isNull()) {
        m_lastError = tr("配置文件 JSON 解析错误: %1").arg(err.errorString());
        return false;
    }

    QJsonObject root = doc.object();

    // CAN 配置
    QJsonObject canObj = root["can"].toObject();
    m_canBackendType = canObj["type"].toInt(0);
    m_canTcpPort = static_cast<quint16>(canObj["tcpPort"].toInt(4005));
    m_canTcpHost = canObj["host"].toString().trimmed();

    // 插件列表（按顺序）
    QJsonArray pluginsArr = root["plugins"].toArray();
    m_pluginOrder.clear();
    for (const QJsonValue &v : pluginsArr) {
        QString id = v.toString().trimmed();
        if (!id.isEmpty())
            m_pluginOrder.append(id);
    }

    // 插件搜索路径（相对应用目录）
    QString pluginPath = root["pluginPath"].toString();
    if (pluginPath.isEmpty())
        pluginPath = QStringLiteral("plugins");
    QDir appDir(QCoreApplication::applicationDirPath());
    m_pluginSearchPath = appDir.absoluteFilePath(pluginPath);

    m_allowEmptyPlugins = root["allowEmptyPlugins"].toBool(false);
    if (m_pluginOrder.isEmpty() && !m_allowEmptyPlugins) {
        m_lastError = tr("配置中未指定插件列表");
        return false;
    }

    m_powerOnSelfTestOnStartup = root["powerOnSelfTestOnStartup"].toBool(false);

    return true;
}

bool EquipmentPluginLoader::initCAN(int backendType, quint16 tcpPort)
{
    if (!m_runtimeFactory)
        m_runtimeFactory = std::make_unique<EquipmentRuntimeFactory>(this);

    TransportOptions options;
    options.canBackendType = backendType;
    options.tcpPort = tcpPort;
    options.tcpRemoteHost = m_canTcpHost;
    m_transport = m_runtimeFactory->createTransport(options);
    if (!m_transport)
        return false;
    return m_transport->open();
}

bool EquipmentPluginLoader::reconnectTransport()
{
    if (!m_transport)
        return false;
    m_transport->close();
    return m_transport->open();
}

bool EquipmentPluginLoader::loadPlugins(const QStringList &pluginIds)
{
    for (const QString &id : pluginIds) {
        QString libPath = resolvePluginPath(id);
        if (libPath.isEmpty()) {
            m_lastError = tr("找不到插件: %1").arg(id);
            return false;
        }

        auto *loader = new QPluginLoader(libPath, this);
        if (!loader->load()) {
            m_lastError = tr("加载插件失败 %1: %2").arg(id, loader->errorString());
            delete loader;
            return false;
        }
        QObject *obj = loader->instance();
        if (!obj) {
            m_lastError = tr("插件 %1 未导出实例").arg(id);
            delete loader;
            return false;
        }

        auto *plugin = qobject_cast<IEquipmentPlugin *>(obj);
        if (!plugin) {
            m_lastError = tr("插件 %1 未实现 IEquipmentPlugin 接口").arg(id);
            loader->unload();
            delete loader;
            return false;
        }

        if (!plugin->init(m_canManager)) {
            m_lastError = tr("插件 %1 初始化失败").arg(id);
            loader->unload();
            delete loader;
            return false;
        }

        m_loaders.append(loader);
        m_plugins.append(plugin);
        emit pluginLoaded(id);
    }

    return true;
}

QString EquipmentPluginLoader::resolvePluginPath(const QString &pluginId) const
{
    QDir searchDir(m_pluginSearchPath);
    QStringList candidates;

#ifdef Q_OS_WIN
    candidates << QString("lib%1.dll").arg(pluginId)
               << QString("%1.dll").arg(pluginId);
#else
    candidates << QString("lib%1.so").arg(pluginId)
               << QString("%1.so").arg(pluginId);
#endif

    for (const QString &name : candidates) {
        QString path = searchDir.absoluteFilePath(name);
        if (QFile::exists(path))
            return path;
    }

    return {};
}

} // namespace Ms
