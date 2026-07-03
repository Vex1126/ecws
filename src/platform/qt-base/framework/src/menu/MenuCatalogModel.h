#ifndef MENU_CATALOG_MODEL_H
#define MENU_CATALOG_MODEL_H

#include "qtbase_export.h"

#include <QObject>
#include <QStringList>
#include <QVariant>
#include <QJsonArray>
#include <QJsonObject>
#include <QSet>

class WorkbenchModuleHost;
class DatabaseManager;
namespace ec_host::shell {
class EcHostShellBackends;
}

/**
 * 从 config/menu.json 与 WorkbenchModuleHost 合并子菜单。
 * 非空 functionKey 只走 L1 UserBackend 权限；空 key 继承父可见性；
 * 根级 menus 直接子且无父可继承、空 key → UserBackend full-access。
 */
class QT_BASE_EXPORT MenuCatalogModel : public QObject {
    Q_OBJECT
    Q_PROPERTY(QStringList topTabLabels READ topTabLabels NOTIFY catalogChanged)
    Q_PROPERTY(QVariantList menuGroups READ menuGroups NOTIFY catalogChanged)
    Q_PROPERTY(QVariantList navItems READ navItems NOTIFY catalogChanged)

public:
    explicit MenuCatalogModel(QObject* parent = nullptr);

    void setWorkbenchHost(WorkbenchModuleHost* host);
    void setDatabaseManager(DatabaseManager* db);
    void setShellBackends(ec_host::shell::EcHostShellBackends* shellBackends);

    QStringList topTabLabels() const { return m_topTabLabels; }
    QVariantList menuGroups() const { return m_menuGroups; }
    QVariantList navItems() const { return m_navItems; }

    Q_INVOKABLE void rebuild();
    Q_INVOKABLE void reloadPermissions();

    Q_INVOKABLE int tabIndexForRoute(const QString& route) const;
    Q_INVOKABLE bool routeAllowed(const QString& route) const;

signals:
    void catalogChanged();

private:
    bool loadMenuRoot(QJsonObject* out, QString* errorOut) const;
    static int viewIndexForBuiltinRoute(const QString& route);

    void recomputeOutputsFromCache();
    void rebuildRouteAllowedIndex();

    bool itemVisible(const QVariantMap& item, bool parentVisibleForInherit, bool rootMenuDirectEmptyKey) const;

    void appendSecondaryRowForTop(const QJsonObject& top, QVariantList& row) const;
    void appendNavItemsFromMenus(const QJsonArray& menus, QVariantList& nav);

    QVariantMap navItemFromBuiltinObject(const QJsonObject& o) const;
    QVariantMap navItemFromPluginRoot(const QJsonObject& top) const;

    QVariantMap makeRowItem(const QJsonObject& sourceJson, const QString& route, const QString& text,
        const QString& iconName, bool rootMenuDirectEmptyKey, bool parentVisibleForInherit) const;

    bool visibleForPluginTopMenu(const QJsonObject& top) const;
    bool visibleForGroupChildPlugin(const QJsonObject& child) const;

    void flattenDllMenu(const QJsonArray& nodes, const QString& moduleId, bool prependRoot,
        const QString& rootTitle, const QString& rootIcon, const QString& prependFunctionKey,
        bool rootMenuDirectEmptyKey, bool pluginParentVisibleForInherit, QVariantList& row) const;
    void flattenDllRecursive(const QJsonArray& nodes, const QString& moduleId,
        bool pluginParentVisibleForInherit, QVariantList& row) const;

    static QString nodeText(const QJsonObject& o);
    static QString nodeIcon(const QJsonObject& o);
    static QString nodeRoute(const QJsonObject& o, const QString& moduleId);
    static QString nodeFunctionKey(const QJsonObject& o);

    bool routeBelongsToTop(const QJsonObject& top, const QString& route) const;

    WorkbenchModuleHost* m_host = nullptr;
    DatabaseManager* m_db = nullptr;
    ec_host::shell::EcHostShellBackends* m_shellBackends = nullptr;
    QJsonObject m_menuRoot;

    QStringList m_topTabLabels;
    QVariantList m_menuGroups;
    QVariantList m_navItems;

    QSet<QString> m_allowedRoutes;
};

#endif
