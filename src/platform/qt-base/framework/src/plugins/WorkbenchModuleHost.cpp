#include "WorkbenchModuleHost.h"
#include "LoggerDll.h"
#include "menu/MenuJson.h"

#include <QQmlEngine>
#include <QLibrary>
#include <QCoreApplication>
#include <QDir>
#include <QJsonDocument>
#include <QJsonParseError>
#include <QSet>
#include <QVector>
#include <QUrl>
#include <QtGlobal>
#include <QFile>
#include <QFileInfo>
#include <QStringList>
#include <algorithm>
#include <cstdio>

namespace {

QStringList pluginDllCandidatePaths(const QString& appDir, const QString& dllName)
{
    QStringList out;
    if (dllName.isEmpty())
        return out;
    const QString norm = QDir::cleanPath(appDir);
    QDir ad(appDir);
    out << ad.filePath(dllName);
    out << QDir::cleanPath(norm + QStringLiteral("/plugins/") + dllName);
#ifdef Q_OS_WIN
    if (!dllName.startsWith(QStringLiteral("lib"), Qt::CaseInsensitive))
        out << QDir::cleanPath(norm + QStringLiteral("/lib") + dllName);
#endif
    QStringList uniq;
    for (const QString& p : out) {
        if (!uniq.contains(p))
            uniq.append(p);
    }
    return uniq;
}

QString resolveMainQmlPath(const QString& raw, const QString& dllPath)
{
    QString p = raw.trimmed();
    if (p.startsWith(QLatin1String("qrc:")) || p.startsWith(QLatin1String("file:")))
        return p;
    if (p.startsWith(QLatin1Char('/')) || (p.length() > 2 && p.at(1) == QLatin1Char(':')))
        return QUrl::fromLocalFile(p).toString();
    QFileInfo fi(dllPath);
    const QString abs = fi.absolutePath() + QLatin1Char('/') + p;
    return QUrl::fromLocalFile(abs).toString();
}

struct PluginNodeInfo {
    QJsonObject node;
    int disc = 0;
    int sortKey() const
    {
        return node.contains(QStringLiteral("loadOrder")) ? node.value(QStringLiteral("loadOrder")).toInt()
            : (1000000 + disc);
    }
};

void collectPluginNodesRecursive(const QJsonArray& nodes, QVector<PluginNodeInfo>& out, int& disc)
{
    for (const QJsonValue& v : nodes) {
        if (!v.isObject())
            continue;
        const QJsonObject o = v.toObject();
        const QString type = o.value(QStringLiteral("type")).toString();
        if (type == QStringLiteral("plugin"))
            out.append(PluginNodeInfo{o, disc++});
        const QJsonArray ch = o.value(QStringLiteral("children")).toArray();
        if (!ch.isEmpty())
            collectPluginNodesRecursive(ch, out, disc);
    }
}

QJsonObject makeLoadEntryFromPluginNode(const QJsonObject& pluginNode, int sortOrder)
{
    QJsonObject e;
    e.insert(QStringLiteral("dll"), pluginNode.value(QStringLiteral("dll")).toString().trimmed());
    e.insert(QStringLiteral("moduleId"), pluginNode.value(QStringLiteral("moduleId")).toString().trimmed());
    const QString title = pluginNode.value(QStringLiteral("title")).toString();
    if (!title.isEmpty())
        e.insert(QStringLiteral("title"), title);
    if (pluginNode.contains(QStringLiteral("isHome")))
        e.insert(QStringLiteral("isHome"), pluginNode.value(QStringLiteral("isHome")));
    e.insert(QStringLiteral("sortOrder"), sortOrder);
    return e;
}

} // namespace

WorkbenchModuleHost::WorkbenchModuleHost(QObject* parent)
    : QObject(parent)
{
}

WorkbenchModuleHost::~WorkbenchModuleHost()
{
    unloadAll();
}

void WorkbenchModuleHost::setQmlEngine(QQmlEngine* engine)
{
    m_engine = engine;
}

QString WorkbenchModuleHost::pluginsDirectory() const
{
    return QCoreApplication::applicationDirPath();
}

void WorkbenchModuleHost::unloadAll()
{
    m_modules.clear();
    m_routeToMainQml.clear();
    m_moduleIdToChildMenu.clear();
    m_manifestEntries = QJsonArray();
    m_loadedPlugins = QJsonArray();
    m_homeModuleId.clear();
}

void WorkbenchModuleHost::reloadFromManifest()
{
    unloadAll();
    const QString appDir = QCoreApplication::applicationDirPath();
    Logger_InfoM("system", "WorkbenchModuleHost", "reloadFromManifest: appDir=%s (plugins from menu.json)", qPrintable(appDir));
    fprintf(stderr, "[qt-base][WorkbenchModuleHost] reloadFromManifest appDir=%s menu.json\n", qPrintable(appDir));

    QJsonObject root;
    QString menuErr;
    if (!MenuJson::loadRoot(&root, &menuErr)) {
        Logger_WarnM("system", "WorkbenchModuleHost", "Cannot load menu.json: %s", qPrintable(menuErr));
        emit pluginsChanged();
        return;
    }

    const QJsonArray menus = root.value(QStringLiteral("menus")).toArray();
    QVector<PluginNodeInfo> raw;
    int disc = 0;
    collectPluginNodesRecursive(menus, raw, disc);

    QVector<PluginNodeInfo> unique;
    unique.reserve(raw.size());
    QSet<QString> seenModule;
    for (const PluginNodeInfo& p : raw) {
        const QString mid = p.node.value(QStringLiteral("moduleId")).toString().trimmed();
        if (mid.isEmpty()) {
            Logger_WarnM("system", "WorkbenchModuleHost", "plugin node missing moduleId (id=%s)",
                qPrintable(p.node.value(QStringLiteral("id")).toString()));
            continue;
        }
        if (seenModule.contains(mid)) {
            Logger_WarnM("system", "WorkbenchModuleHost", "duplicate moduleId in menu.json ignored: %s", qPrintable(mid));
            continue;
        }
        seenModule.insert(mid);
        unique.append(p);
    }

    std::stable_sort(unique.begin(), unique.end(), [](const PluginNodeInfo& a, const PluginNodeInfo& b) {
        return a.sortKey() < b.sortKey();
    });

    QVector<QJsonObject> loadEntries;
    loadEntries.reserve(unique.size());
    for (const PluginNodeInfo& p : unique) {
        const QString dll = p.node.value(QStringLiteral("dll")).toString().trimmed();
        if (dll.isEmpty()) {
            Logger_WarnM("system", "WorkbenchModuleHost", "plugin node missing dll (moduleId=%s)",
                qPrintable(p.node.value(QStringLiteral("moduleId")).toString()));
            continue;
        }
        loadEntries.append(makeLoadEntryFromPluginNode(p.node, p.sortKey()));
    }

    m_manifestEntries = QJsonArray();
    for (const QJsonObject& e : loadEntries)
        m_manifestEntries.append(e);

    Logger_InfoM("system", "WorkbenchModuleHost", "menu.json plugin entries: %d", static_cast<int>(loadEntries.size()));

    int failCount = 0;
    for (const QJsonObject& o : loadEntries) {
        const QString dll = o.value(QStringLiteral("dll")).toString();
        Logger_InfoM("system", "WorkbenchModuleHost", "try load plugin entry: dll=%s moduleId=%s sortOrder=%d",
            qPrintable(dll),
            qPrintable(o.value(QStringLiteral("moduleId")).toString()),
            o.value(QStringLiteral("sortOrder")).toInt());
        if (!loadOne(o))
            ++failCount;
    }

    Logger_InfoM("system", "WorkbenchModuleHost", "reload finished: loaded=%d failed=%d manifestEntries=%d",
        static_cast<int>(m_modules.size()),
        failCount,
        static_cast<int>(loadEntries.size()));
    fprintf(stderr, "[qt-base][WorkbenchModuleHost] reload finished: loaded=%d failed=%d manifestEntries=%d\n",
        static_cast<int>(m_modules.size()),
        failCount,
        static_cast<int>(loadEntries.size()));

    for (const auto& m : m_modules) {
        QJsonObject jo;
        jo.insert(QStringLiteral("moduleId"), m->moduleId);
        jo.insert(QStringLiteral("title"), m->displayTitle);
        jo.insert(QStringLiteral("iconName"), m->iconName);
        jo.insert(QStringLiteral("isHome"), m->isHome);
        jo.insert(QStringLiteral("sortOrder"), m->sortOrder);
        jo.insert(QStringLiteral("mainQml"), m->mainQmlPath);
        jo.insert(QStringLiteral("childMenu"), m->childMenu);
        m_loadedPlugins.append(jo);
    }

    emit pluginsChanged();
}

bool WorkbenchModuleHost::loadOne(const QJsonObject& manifestEntry)
{
    const QString dllName = manifestEntry.value(QStringLiteral("dll")).toString().trimmed();
    if (dllName.isEmpty()) {
        Logger_WarnM("system", "WorkbenchModuleHost", "plugin entry missing dll");
        return false;
    }

    const QString appDir = QCoreApplication::applicationDirPath();
    const QStringList candidates = pluginDllCandidatePaths(appDir, dllName);
    std::unique_ptr<QLibrary> lib;
    QString pathUsed;
    for (const QString& p : candidates) {
        fprintf(stderr, "[qt-base][WorkbenchModuleHost] try DLL path=%s exists=%d\n",
            qPrintable(p), QFileInfo::exists(p) ? 1 : 0);
        auto tryLib = std::make_unique<QLibrary>(p);
        if (tryLib->load()) {
            lib = std::move(tryLib);
            pathUsed = p;
            break;
        }
        Logger_WarnM("system", "WorkbenchModuleHost", "QLibrary::load failed path=%s error=%s", qPrintable(p), qPrintable(tryLib->errorString()));
        fprintf(stderr, "[qt-base][WorkbenchModuleHost] load failed: %s | %s\n", qPrintable(p), qPrintable(tryLib->errorString()));
    }
    if (!lib) {
        Logger_WarnM("system", "WorkbenchModuleHost", "all DLL candidates failed for %s (see stderr for paths)", qPrintable(dllName));
        fprintf(stderr, "[qt-base][WorkbenchModuleHost] giving up on dll=%s (menu.json lists it but file/load failed)\n", qPrintable(dllName));
        return false;
    }

    auto fn = reinterpret_cast<WbGetExportsFn>(lib->resolve(WORKBENCH_MODULE_EXPORT_SYM));
    if (!fn) {
        Logger_WarnM("system", "WorkbenchModuleHost", "Missing export symbol %s in %s", WORKBENCH_MODULE_EXPORT_SYM, qPrintable(pathUsed));
        lib->unload();
        return false;
    }

    const WorkbenchModuleExports* exp = fn();
    if (!exp || exp->version < 1 || !exp->module_id || !exp->main_qml_path) {
        Logger_WarnM("system", "WorkbenchModuleHost", "Invalid WorkbenchModuleExports in %s (version/module_id/main_qml_path)", qPrintable(pathUsed));
        lib->unload();
        return false;
    }

    auto mod = std::make_unique<LoadedModule>();
    mod->library = std::move(lib);
    mod->dllFileName = dllName;
    mod->moduleId = QString::fromUtf8(exp->module_id());
    if (mod->moduleId.isEmpty())
        mod->moduleId = manifestEntry.value(QStringLiteral("moduleId")).toString();
    if (mod->moduleId.isEmpty()) {
        Logger_WarnM("system", "WorkbenchModuleHost", "moduleId empty for %s", qPrintable(pathUsed));
        mod->library->unload();
        return false;
    }

    const QString titleOverride = manifestEntry.value(QStringLiteral("title")).toString().trimmed();
    mod->displayTitle = titleOverride.isEmpty() ? QString::fromUtf8(exp->display_title ? exp->display_title() : "") : titleOverride;
    if (mod->displayTitle.isEmpty())
        mod->displayTitle = mod->moduleId;

    mod->iconName = QString::fromUtf8(exp->icon_name ? exp->icon_name() : "methodEdit");

    mod->mainQmlPath = resolveMainQmlPath(QString::fromUtf8(exp->main_qml_path()), pathUsed);

    if (exp->child_menu_json) {
        const char* cmj = exp->child_menu_json();
        const QByteArray cj = cmj ? QByteArray(cmj) : QByteArray();
        QJsonParseError pe;
        const QJsonDocument sd = QJsonDocument::fromJson(cj, &pe);
        if (sd.isArray())
            mod->childMenu = sd.array();
        else if (pe.error != QJsonParseError::NoError)
            Logger_WarnM("system", "WorkbenchModuleHost", "child_menu_json parse error for %s: %s", qPrintable(mod->moduleId), qPrintable(pe.errorString()));
        else if (!cj.isEmpty())
            Logger_WarnM("system", "WorkbenchModuleHost", "child_menu_json for %s is not a JSON array", qPrintable(mod->moduleId));
    }

    mod->isHome = manifestEntry.value(QStringLiteral("首页")).toBool(false) || manifestEntry.value(QStringLiteral("isHome")).toBool(false);
    mod->sortOrder = manifestEntry.value(QStringLiteral("sortOrder")).toInt(0);
    mod->exports = exp;

    if (m_engine && exp->on_engine_init) {
        const int r = exp->on_engine_init(m_engine);
        if (r != 0)
            Logger_WarnM("system", "WorkbenchModuleHost", "on_engine_init returned %d for %s", r, qPrintable(mod->moduleId));
    }

    const QString pluginRoot = QStringLiteral("plugin:") + mod->moduleId;
    m_routeToMainQml.insert(pluginRoot, mod->mainQmlPath);

    if (mod->isHome) {
        m_homeModuleId = mod->moduleId;
        m_routeToMainQml.insert(QStringLiteral("builtin:home"), mod->mainQmlPath);
    }

    Logger_InfoM("system", "WorkbenchModuleHost", "plugin OK: moduleId=%s title=%s path=%s mainQml=%s isHome=%d",
        qPrintable(mod->moduleId),
        qPrintable(mod->displayTitle),
        qPrintable(pathUsed),
        qPrintable(mod->mainQmlPath),
        mod->isHome ? 1 : 0);

    m_moduleIdToChildMenu.insert(mod->moduleId, mod->childMenu);
    m_modules.push_back(std::move(mod));
    return true;
}

QString WorkbenchModuleHost::routeKey(const QString& route) const
{
    if (route.startsWith(QStringLiteral("plugin:"))) {
        const QString rest = route.mid(QStringLiteral("plugin:").length());
        const int slash = rest.indexOf(QLatin1Char('/'));
        if (slash > 0)
            return QStringLiteral("plugin:") + rest.left(slash);
    }
    return route;
}

QString WorkbenchModuleHost::mainQmlForRoute(const QString& route) const
{
    const QString key = routeKey(route);
    const QString qml = m_routeToMainQml.value(key);
    /* 仅插件路由打日志，避免在主界面反复求值 binding 时刷屏 */
    if (route.startsWith(QLatin1String("plugin:")) || !qml.isEmpty()) {
        fprintf(stderr, "[qt-base][WorkbenchModuleHost] mainQmlForRoute route=%s routeKey=%s -> %s\n",
                qPrintable(route), qPrintable(key),
                qml.isEmpty() ? "(empty)" : qPrintable(qml));
        fflush(stderr);
    }
    return qml;
}

QJsonArray WorkbenchModuleHost::childMenuForModule(const QString& moduleId) const
{
    return m_moduleIdToChildMenu.value(moduleId);
}

bool WorkbenchModuleHost::moduleIsHome(const QString& moduleId) const
{
    return moduleId == m_homeModuleId;
}

bool WorkbenchModuleHost::routeIsPlugin(const QString& route) const
{
    return route.startsWith(QStringLiteral("plugin:"));
}

QString WorkbenchModuleHost::moduleIdFromRoute(const QString& route) const
{
    if (route.startsWith(QStringLiteral("plugin:")))
        return route.mid(QStringLiteral("plugin:").length()).split(QLatin1Char('/')).constFirst();
    if (route == QStringLiteral("builtin:home") && !m_homeModuleId.isEmpty())
        return m_homeModuleId;
    return QString();
}
