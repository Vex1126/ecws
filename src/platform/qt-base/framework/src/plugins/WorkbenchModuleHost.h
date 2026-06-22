#ifndef WORKBENCH_MODULE_HOST_H
#define WORKBENCH_MODULE_HOST_H

#include "qtbase_export.h"
#include "plugins/workbench_module_api.h"

#include <QObject>
#include <QJsonArray>
#include <QJsonObject>
#include <QHash>
#include <memory>
#include <vector>

class QQmlEngine;
class QLibrary;

/**
 * 从 \<applicationDir\>/config/menu.json 遍历 `type: plugin` 节点（含 dll / loadOrder），加载 DLL 并合并元数据；向 QML 暴露路由与二级菜单。
 * `manifestEntries` 为推导出的加载条目（与旧 manifest 形状兼容）。
 */
class QT_BASE_EXPORT WorkbenchModuleHost : public QObject {
    Q_OBJECT
    Q_PROPERTY(QJsonArray manifestEntries READ manifestEntries NOTIFY pluginsChanged)
    Q_PROPERTY(QJsonArray loadedPlugins READ loadedPlugins NOTIFY pluginsChanged)
    Q_PROPERTY(QString homeModuleId READ homeModuleId NOTIFY pluginsChanged)
    Q_PROPERTY(QString pluginsDirectory READ pluginsDirectory CONSTANT)

public:
    explicit WorkbenchModuleHost(QObject* parent = nullptr);
    ~WorkbenchModuleHost() override;

    void setQmlEngine(QQmlEngine* engine);
    /// 重新读取 config/menu.json 中的插件节点并加载 DLL（方法名保留以兼容 QML）
    Q_INVOKABLE void reloadFromManifest();

    QJsonArray manifestEntries() const { return m_manifestEntries; }
    QJsonArray loadedPlugins() const { return m_loadedPlugins; }
    QString homeModuleId() const { return m_homeModuleId; }
    QString pluginsDirectory() const;

    Q_INVOKABLE QString mainQmlForRoute(const QString& route) const;
    /// 某模块 DLL 提供的子菜单 JSON 数组（合并进菜单树用）
    Q_INVOKABLE QJsonArray childMenuForModule(const QString& moduleId) const;
    Q_INVOKABLE bool moduleIsHome(const QString& moduleId) const;
    /// 供 QML 绑定：当前路由（builtin:home / plugin:xxx / builtin:settings …）
    Q_INVOKABLE bool routeIsPlugin(const QString& route) const;
    Q_INVOKABLE QString moduleIdFromRoute(const QString& route) const;

signals:
    void pluginsChanged();

private:
    struct LoadedModule {
        std::unique_ptr<QLibrary> library;
        QString moduleId;
        QString dllFileName;
        QString displayTitle;
        QString iconName;
        QString mainQmlPath;
        QJsonArray childMenu;
        const WorkbenchModuleExports* exports = nullptr;
        bool isHome = false;
        int sortOrder = 0;
    };

    void unloadAll();
    bool loadOne(const QJsonObject& manifestEntry);
    /// plugin:mod/sub → plugin:mod；其它路由原样
    QString routeKey(const QString& route) const;

    QQmlEngine* m_engine = nullptr;
    QJsonArray m_manifestEntries;
    QJsonArray m_loadedPlugins;
    QString m_homeModuleId;
    std::vector<std::unique_ptr<LoadedModule>> m_modules;
    QHash<QString, QString> m_routeToMainQml;
    QHash<QString, QJsonArray> m_moduleIdToChildMenu;
};

#endif
