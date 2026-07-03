#include "MenuCatalogModel.h"
#include "bentchtop/EcHostShellBackends.h"
#include "menu/MenuJson.h"
#include "plugins/WorkbenchModuleHost.h"
#include "db/DatabaseManager.h"

#include <QJsonArray>
#include <QHash>

MenuCatalogModel::MenuCatalogModel(QObject* parent)
    : QObject(parent)
{
}

void MenuCatalogModel::setWorkbenchHost(WorkbenchModuleHost* host)
{
    m_host = host;
}

void MenuCatalogModel::setDatabaseManager(DatabaseManager* db)
{
    m_db = db;
}

void MenuCatalogModel::setShellBackends(ec_host::shell::EcHostShellBackends* shellBackends)
{
    m_shellBackends = shellBackends;
}

void MenuCatalogModel::rebuild()
{
    QString err;
    QJsonObject root;
    if (!loadMenuRoot(&root, &err)) {
        m_menuRoot = QJsonObject();
        m_topTabLabels = QStringList() << QStringLiteral("首页") << QStringLiteral("系统") << QStringLiteral("帮助");
        QVariantList g;
        for (int i = 0; i < 3; ++i)
            g.append(QVariant::fromValue(QVariantList()));
        m_menuGroups = g;
        m_navItems.clear();
        m_allowedRoutes.clear();
        emit catalogChanged();
        return;
    }

    m_menuRoot = root;
    recomputeOutputsFromCache();
}

void MenuCatalogModel::reloadPermissions()
{
    if (m_menuRoot.isEmpty())
        return;
    recomputeOutputsFromCache();
}

void MenuCatalogModel::recomputeOutputsFromCache()
{
    const QJsonArray menus = m_menuRoot.value(QStringLiteral("menus")).toArray();

    QStringList tabs;
    QVariantList groups;
    tabs.reserve(menus.size());
    groups.reserve(menus.size());

    for (const QJsonValue& mv : menus) {
        if (!mv.isObject())
            continue;
        const QJsonObject top = mv.toObject();
        QVariantList row;
        appendSecondaryRowForTop(top, row);
        tabs.append(top.value(QStringLiteral("title")).toString());
        groups.append(QVariant::fromValue(row));
    }

    QVariantList nav;
    appendNavItemsFromMenus(menus, nav);

    m_topTabLabels = tabs;
    m_menuGroups = groups;
    m_navItems = nav;
    rebuildRouteAllowedIndex();
    emit catalogChanged();
}

bool MenuCatalogModel::itemVisible(const QVariantMap& item, bool parentVisibleForInherit, bool rootMenuDirectEmptyKey) const
{
    if (!m_shellBackends)
        return true;
    const QString fk = item.value(QStringLiteral("functionKey")).toString().trimmed();
    if (!fk.isEmpty()) {
        return m_shellBackends->hasPermissionForFunctionKey(fk);
    }
    if (rootMenuDirectEmptyKey)
        return m_shellBackends->hasFullAccess();
    return parentVisibleForInherit;
}

QVariantMap MenuCatalogModel::makeRowItem(const QJsonObject& sourceJson, const QString& route, const QString& text,
    const QString& iconName, bool rootMenuDirectEmptyKey, bool parentVisibleForInherit) const
{
    QVariantMap m;
    m.insert(QStringLiteral("iconName"), iconName.isEmpty() ? QStringLiteral("methodEdit") : iconName);
    m.insert(QStringLiteral("text"), text);
    m.insert(QStringLiteral("route"), route);
    const QString fk = nodeFunctionKey(sourceJson);
    if (!fk.isEmpty())
        m.insert(QStringLiteral("functionKey"), fk);
    const int vi = viewIndexForBuiltinRoute(route);
    if (vi >= 0)
        m.insert(QStringLiteral("viewIndex"), vi);

    if (!itemVisible(m, parentVisibleForInherit, rootMenuDirectEmptyKey))
        return QVariantMap();
    return m;
}

QString MenuCatalogModel::nodeFunctionKey(const QJsonObject& o)
{
    return o.value(QStringLiteral("functionKey")).toString().trimmed();
}

bool MenuCatalogModel::loadMenuRoot(QJsonObject* out, QString* errorOut) const
{
    return MenuJson::loadRoot(out, errorOut);
}

int MenuCatalogModel::viewIndexForBuiltinRoute(const QString& route)
{
    static const QHash<QString, int> kMap = {
        { QStringLiteral("builtin:home"), 0 },
        { QStringLiteral("builtin:user"), 1 },
        { QStringLiteral("builtin:settings"), 2 },
        { QStringLiteral("builtin:audit"), 3 },
        { QStringLiteral("builtin:log"), 4 },
        { QStringLiteral("builtin:about"), 5 },
        { QStringLiteral("builtin:license"), 6 },
        { QStringLiteral("builtin:process"), 7 },
    };
    return kMap.value(route, -1);
}

QString MenuCatalogModel::nodeText(const QJsonObject& o)
{
    QString t = o.value(QStringLiteral("text")).toString();
    if (t.isEmpty())
        t = o.value(QStringLiteral("title")).toString();
    return t;
}

QString MenuCatalogModel::nodeIcon(const QJsonObject& o)
{
    QString i = o.value(QStringLiteral("iconName")).toString();
    if (i.isEmpty())
        i = o.value(QStringLiteral("icon")).toString();
    if (i.isEmpty())
        i = QStringLiteral("methodEdit");
    return i;
}

QString MenuCatalogModel::nodeRoute(const QJsonObject& o, const QString& moduleId)
{
    QString r = o.value(QStringLiteral("route")).toString();
    if (!r.isEmpty())
        return r;
    QString seg = o.value(QStringLiteral("itemId")).toString();
    if (seg.isEmpty())
        seg = o.value(QStringLiteral("id")).toString();
    if (seg.isEmpty())
        return QString();
    return QStringLiteral("plugin:%1/%2").arg(moduleId, seg);
}

void MenuCatalogModel::flattenDllRecursive(const QJsonArray& nodes, const QString& moduleId,
    bool pluginParentVisibleForInherit, QVariantList& row) const
{
    for (const QJsonValue& v : nodes) {
        if (!v.isObject())
            continue;
        const QJsonObject o = v.toObject();
        const QString route = nodeRoute(o, moduleId);
        const QString text = nodeText(o);
        const QString fk = nodeFunctionKey(o);
        if (route.isEmpty() || text.isEmpty())
            continue;

        QVariantMap m;
        m.insert(QStringLiteral("iconName"), nodeIcon(o));
        m.insert(QStringLiteral("text"), text);
        m.insert(QStringLiteral("route"), route);
        if (!fk.isEmpty())
            m.insert(QStringLiteral("functionKey"), fk);
        if (itemVisible(m, pluginParentVisibleForInherit, false))
            row.append(m);
    }
}

void MenuCatalogModel::flattenDllMenu(const QJsonArray& nodes, const QString& moduleId, bool prependRoot,
    const QString& rootTitle, const QString& rootIcon, const QString& prependFunctionKey,
    bool rootMenuDirectEmptyKey, bool pluginParentVisibleForInherit, QVariantList& row) const
{
    if (prependRoot && !rootTitle.isEmpty()) {
        QVariantMap m;
        m.insert(QStringLiteral("iconName"), rootIcon.isEmpty() ? QStringLiteral("methodEdit") : rootIcon);
        m.insert(QStringLiteral("text"), rootTitle);
        m.insert(QStringLiteral("route"), QStringLiteral("plugin:%1").arg(moduleId));
        if (!prependFunctionKey.isEmpty())
            m.insert(QStringLiteral("functionKey"), prependFunctionKey);
        const bool rootEmptyFlag = prependFunctionKey.isEmpty() && rootMenuDirectEmptyKey;
        if (itemVisible(m, pluginParentVisibleForInherit, rootEmptyFlag))
            row.append(m);
    }
    flattenDllRecursive(nodes, moduleId, pluginParentVisibleForInherit, row);
}

QVariantMap MenuCatalogModel::navItemFromBuiltinObject(const QJsonObject& o) const
{
    const QString route = o.value(QStringLiteral("route")).toString();
    QVariantMap m;
    m.insert(QStringLiteral("iconName"), nodeIcon(o));
    m.insert(QStringLiteral("text"), nodeText(o));
    m.insert(QStringLiteral("route"), route);
    const QString fk = nodeFunctionKey(o);
    if (!fk.isEmpty())
        m.insert(QStringLiteral("functionKey"), fk);
    const int vi = viewIndexForBuiltinRoute(route);
    if (vi >= 0)
        m.insert(QStringLiteral("viewIndex"), vi);
    return m;
}

QVariantMap MenuCatalogModel::navItemFromPluginRoot(const QJsonObject& top) const
{
    QVariantMap m;
    const QString moduleId = top.value(QStringLiteral("moduleId")).toString();
    m.insert(QStringLiteral("iconName"), nodeIcon(top));
    m.insert(QStringLiteral("text"), nodeText(top));
    QString route = top.value(QStringLiteral("route")).toString();
    if (route.isEmpty())
        route = QStringLiteral("plugin:%1").arg(moduleId);
    m.insert(QStringLiteral("route"), route);
    const QString fk = nodeFunctionKey(top);
    if (!fk.isEmpty())
        m.insert(QStringLiteral("functionKey"), fk);
    return m;
}

bool MenuCatalogModel::visibleForPluginTopMenu(const QJsonObject& top) const
{
    const QString fk = nodeFunctionKey(top);
    if (!fk.isEmpty()) {
        QVariantMap m;
        m.insert(QStringLiteral("functionKey"), fk);
        return itemVisible(m, true, false);
    }
    return itemVisible(QVariantMap(), true, true);
}

bool MenuCatalogModel::visibleForGroupChildPlugin(const QJsonObject& child) const
{
    const QString fk = nodeFunctionKey(child);
    if (!fk.isEmpty()) {
        QVariantMap m;
        m.insert(QStringLiteral("functionKey"), fk);
        return itemVisible(m, true, false);
    }
    return itemVisible(QVariantMap(), true, false);
}

void MenuCatalogModel::appendSecondaryRowForTop(const QJsonObject& top, QVariantList& row) const
{
    const QString type = top.value(QStringLiteral("type")).toString();

    if (type == QStringLiteral("plugin")) {
        const QString moduleId = top.value(QStringLiteral("moduleId")).toString();
        const bool isHome = m_host && m_host->moduleIsHome(moduleId);
        const QString cs = top.value(QStringLiteral("childrenSource")).toString();
        const QJsonArray dllArr = m_host ? m_host->childMenuForModule(moduleId) : QJsonArray();
        const QString title = top.value(QStringLiteral("title")).toString();
        const QString icon = nodeIcon(top);
        const QString fkTop = nodeFunctionKey(top);
        const bool rootEmpty = fkTop.isEmpty();
        const bool pluginTabVis = visibleForPluginTopMenu(top);
        if (cs == QStringLiteral("dll") || top.value(QStringLiteral("children")).toArray().isEmpty())
            flattenDllMenu(dllArr, moduleId, false, title, icon, fkTop, rootEmpty, pluginTabVis, row);
        return;
    }

    if (type == QStringLiteral("group")) {
        const QString gfk = nodeFunctionKey(top);
        if (!gfk.isEmpty()) {
            QVariantMap gm;
            gm.insert(QStringLiteral("functionKey"), gfk);
            if (!itemVisible(gm, true, false))
                return;
        }
        const QJsonArray children = top.value(QStringLiteral("children")).toArray();
        for (const QJsonValue& cv : children) {
            if (!cv.isObject())
                continue;
            const QJsonObject child = cv.toObject();
            const QString ctype = child.value(QStringLiteral("type")).toString();
            if (ctype == QStringLiteral("builtin")) {
                const QString route = child.value(QStringLiteral("route")).toString();
                const QVariantMap m = makeRowItem(child, route, nodeText(child), nodeIcon(child), false, true);
                if (!m.isEmpty())
                    row.append(m);
                continue;
            }
            if (ctype == QStringLiteral("plugin")) {
                const QString moduleId = child.value(QStringLiteral("moduleId")).toString();
                const bool isHome = m_host && m_host->moduleIsHome(moduleId);
                const QString cs = child.value(QStringLiteral("childrenSource")).toString();
                const QJsonArray dllArr = m_host ? m_host->childMenuForModule(moduleId) : QJsonArray();
                const QString title = child.value(QStringLiteral("title")).toString();
                const QString icon = nodeIcon(child);
                const QString fkChild = nodeFunctionKey(child);
                const bool rootEmpty = fkChild.isEmpty();
                const bool pluginBranchVis = visibleForGroupChildPlugin(child);
                if (cs == QStringLiteral("dll") || child.value(QStringLiteral("children")).toArray().isEmpty())
                    flattenDllMenu(dllArr, moduleId, false, title, icon, fkChild, rootEmpty, pluginBranchVis, row);
            }
        }
    }
}

void MenuCatalogModel::appendNavItemsFromMenus(const QJsonArray& menus, QVariantList& nav)
{
    for (int i = 0; i < menus.size(); ++i) {
        const QJsonObject top = menus.at(i).toObject();
        const QString type = top.value(QStringLiteral("type")).toString();

        if (i == 0 && type == QStringLiteral("group")) {
            const QString gfk = nodeFunctionKey(top);
            if (!gfk.isEmpty()) {
                QVariantMap gm;
                gm.insert(QStringLiteral("functionKey"), gfk);
                if (!itemVisible(gm, true, false))
                    continue;
            }
            const QJsonArray children = top.value(QStringLiteral("children")).toArray();
            for (const QJsonValue& cv : children) {
                if (!cv.isObject())
                    continue;
                const QJsonObject c = cv.toObject();
                if (c.value(QStringLiteral("type")).toString() == QStringLiteral("builtin")) {
                    const QVariantMap m = navItemFromBuiltinObject(c);
                    if (itemVisible(m, true, false))
                        nav.append(m);
                }
            }
            continue;
        }

        if (type == QStringLiteral("plugin")) {
            const QString moduleId = top.value(QStringLiteral("moduleId")).toString();
            if (m_host && !m_host->moduleIsHome(moduleId)) {
                const QVariantMap m = navItemFromPluginRoot(top);
                const bool rootEmpty = nodeFunctionKey(top).isEmpty();
                if (itemVisible(m, true, rootEmpty))
                    nav.append(m);
            }
            continue;
        }

        if (type == QStringLiteral("group")) {
            const QString id = top.value(QStringLiteral("id")).toString();
            if (id.contains(QStringLiteral("system")) || id.contains(QStringLiteral("help"))) {
                const QString gfk = nodeFunctionKey(top);
                if (!gfk.isEmpty()) {
                    QVariantMap gm;
                    gm.insert(QStringLiteral("functionKey"), gfk);
                    if (!itemVisible(gm, true, false))
                        continue;
                }
                const QJsonArray children = top.value(QStringLiteral("children")).toArray();
                for (const QJsonValue& cv : children) {
                    if (!cv.isObject())
                        continue;
                    const QJsonObject c = cv.toObject();
                    if (c.value(QStringLiteral("type")).toString() == QStringLiteral("builtin")) {
                        const QVariantMap m = navItemFromBuiltinObject(c);
                        if (itemVisible(m, true, false))
                            nav.append(m);
                    }
                }
            }
        }
    }
}

void MenuCatalogModel::rebuildRouteAllowedIndex()
{
    m_allowedRoutes.clear();
    for (const QVariant& gv : m_menuGroups) {
        const QVariantList row = gv.toList();
        for (const QVariant& iv : row) {
            const QVariantMap m = iv.toMap();
            const QString r = m.value(QStringLiteral("route")).toString();
            if (!r.isEmpty())
                m_allowedRoutes.insert(r);
        }
    }
    for (const QVariant& nv : m_navItems) {
        const QVariantMap m = nv.toMap();
        const QString r = m.value(QStringLiteral("route")).toString();
        if (!r.isEmpty())
            m_allowedRoutes.insert(r);
    }
}

bool MenuCatalogModel::routeBelongsToTop(const QJsonObject& top, const QString& route) const
{
    const QString type = top.value(QStringLiteral("type")).toString();

    if (type == QStringLiteral("plugin")) {
        const QString moduleId = top.value(QStringLiteral("moduleId")).toString();
        if (route.startsWith(QStringLiteral("plugin:"))) {
            const QString rest = route.mid(QStringLiteral("plugin:").length());
            const QString first = rest.split(QLatin1Char('/')).constFirst();
            return first == moduleId;
        }
        return false;
    }

    if (type == QStringLiteral("group")) {
        const QJsonArray children = top.value(QStringLiteral("children")).toArray();
        for (const QJsonValue& cv : children) {
            if (!cv.isObject())
                continue;
            const QJsonObject c = cv.toObject();
            const QString ctype = c.value(QStringLiteral("type")).toString();
            if (ctype == QStringLiteral("builtin")) {
                if (c.value(QStringLiteral("route")).toString() == route)
                    return true;
            } else if (ctype == QStringLiteral("plugin")) {
                const QString moduleId = c.value(QStringLiteral("moduleId")).toString();
                if (route.startsWith(QStringLiteral("plugin:"))) {
                    const QString rest = route.mid(QStringLiteral("plugin:").length());
                    const QString first = rest.split(QLatin1Char('/')).constFirst();
                    if (first == moduleId)
                        return true;
                }
            }
        }
    }

    return false;
}

int MenuCatalogModel::tabIndexForRoute(const QString& route) const
{
    const QJsonArray menus = m_menuRoot.value(QStringLiteral("menus")).toArray();
    // Must match recomputeOutputsFromCache(): one tab per top-level menus[] entry (same index as topTabLabels / menuGroups).
    for (int i = 0; i < menus.size(); ++i) {
        const QJsonObject top = menus.at(i).toObject();
        if (routeBelongsToTop(top, route))
            return i;
    }
    return 0;
}

bool MenuCatalogModel::routeAllowed(const QString& route) const
{
    return m_allowedRoutes.contains(route);
}
