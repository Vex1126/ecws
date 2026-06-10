#include "MethodLibraryStore.h"

#include <QtCore/QDate>
#include <QtCore/QDateTime>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QSettings>
#include <QtCore/QStandardPaths>
#include <QtQml/QQmlEngine>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

namespace {

QVariantMap methodFromJson(const QJsonObject &obj)
{
    QVariantMap m;
    for (auto it = obj.begin(); it != obj.end(); ++it)
        m.insert(it.key(), it.value().toVariant());
    return m;
}

QJsonObject methodToJson(const QVariantMap &method)
{
    QJsonObject obj;
    for (auto it = method.cbegin(); it != method.cend(); ++it)
        obj.insert(it.key(), QJsonValue::fromVariant(it.value()));
    return obj;
}

} // namespace

MethodLibraryStore::MethodLibraryStore(QObject *parent)
    : QObject(parent)
{
    loadPersistedData();
    if (m_favorites.isEmpty()) {
        m_favorites = QStringList{QStringLiteral("SYS-001"),
                                  QStringLiteral("SYS-014"),
                                  QStringLiteral("SYS-027")};
        persistFavorites();
    }
    if (m_customMethods.isEmpty()) {
        m_customMethods = QVariantList{
            makeMethod(QStringLiteral("USR-001"),
                       QStringLiteral("锂电池快速筛选"),
                       QStringLiteral("Li-Battery Quick Screen"),
                       QStringLiteral("自定义"),
                       QStringLiteral("custom"),
                       QStringLiteral("基于CV+EIS的快速筛选流程"),
                       16,
                       QStringLiteral("star"),
                       QStringLiteral("张研究员"),
                       QStringLiteral("2026-05-15")),
            makeMethod(QStringLiteral("USR-002"),
                       QStringLiteral("腐蚀评估组合"),
                       QStringLiteral("Corrosion Assessment"),
                       QStringLiteral("自定义"),
                       QStringLiteral("custom"),
                       QStringLiteral("Tafel+EIS腐蚀测试"),
                       14,
                       QStringLiteral("star"),
                       QStringLiteral("李工程师"),
                       QStringLiteral("2026-05-10")),
            makeMethod(QStringLiteral("USR-003"),
                       QStringLiteral("传感器性能测试"),
                       QStringLiteral("Sensor Performance"),
                       QStringLiteral("自定义"),
                       QStringLiteral("custom"),
                       QStringLiteral("DPV+计时电流组合"),
                       12,
                       QStringLiteral("star"),
                       QStringLiteral("王博士"),
                       QStringLiteral("2026-05-08")),
        };
        persistCustomMethods();
    }
}

MethodLibraryStore *MethodLibraryStore::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    auto *store = new MethodLibraryStore();
    engine->setObjectOwnership(store, QQmlEngine::CppOwnership);
    return store;
}

QVariantMap MethodLibraryStore::makeMethod(const QString &id,
                                           const QString &name,
                                           const QString &nameEn,
                                           const QString &category,
                                           const QString &type,
                                           const QString &description,
                                           int parameters,
                                           const QString &icon,
                                           const QString &createdBy,
                                           const QString &lastModified) const
{
    QVariantMap m;
    m.insert(QStringLiteral("id"), id);
    m.insert(QStringLiteral("name"), name);
    m.insert(QStringLiteral("nameEn"), nameEn);
    m.insert(QStringLiteral("category"), category);
    m.insert(QStringLiteral("type"), type);
    m.insert(QStringLiteral("description"), description);
    m.insert(QStringLiteral("parameters"), parameters);
    m.insert(QStringLiteral("icon"), icon);
    if (!createdBy.isEmpty())
        m.insert(QStringLiteral("createdBy"), createdBy);
    if (!lastModified.isEmpty())
        m.insert(QStringLiteral("lastModified"), lastModified);
    return m;
}

int MethodLibraryStore::systemMethodCount() const
{
    return systemMethods().size();
}

QVariantList MethodLibraryStore::systemMethods() const
{
    return QVariantList{
        makeMethod(QStringLiteral("SYS-001"), QStringLiteral("循环伏安法"), QStringLiteral("CV"),
                   QStringLiteral("伏安法"), QStringLiteral("system"),
                   QStringLiteral("循环伏安扫描测试"), 8, QStringLiteral("activity")),
        makeMethod(QStringLiteral("SYS-002"), QStringLiteral("线性扫描伏安法"), QStringLiteral("LSV"),
                   QStringLiteral("伏安法"), QStringLiteral("system"),
                   QStringLiteral("线性扫描伏安测试"), 7, QStringLiteral("lineChart")),
        makeMethod(QStringLiteral("SYS-003"), QStringLiteral("Tafel 图"), QStringLiteral("TAFEL"),
                   QStringLiteral("伏安法"), QStringLiteral("system"),
                   QStringLiteral("Tafel极化曲线"), 8, QStringLiteral("lineChart")),
        makeMethod(QStringLiteral("SYS-004"), QStringLiteral("电位溶出分析"), QStringLiteral("PSA"),
                   QStringLiteral("伏安法"), QStringLiteral("system"),
                   QStringLiteral("电位溶出分析"), 8, QStringLiteral("lineChart")),
        makeMethod(QStringLiteral("SYS-005"), QStringLiteral("阶梯波伏安法"), QStringLiteral("SCV"),
                   QStringLiteral("伏安法"), QStringLiteral("system"),
                   QStringLiteral("阶梯波伏安法"), 9, QStringLiteral("activity")),
        makeMethod(QStringLiteral("SYS-006"), QStringLiteral("计时电流法"), QStringLiteral("CA"),
                   QStringLiteral("计时法"), QStringLiteral("system"),
                   QStringLiteral("计时电流测试"), 6, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-007"), QStringLiteral("计时电量法"), QStringLiteral("CC"),
                   QStringLiteral("计时法"), QStringLiteral("system"),
                   QStringLiteral("计时电量测试"), 6, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-008"), QStringLiteral("差分脉冲伏安法"), QStringLiteral("DPV"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("差分脉冲伏安"), 10, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-009"), QStringLiteral("常规脉冲伏安法"), QStringLiteral("NPV"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("常规脉冲伏安"), 9, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-010"), QStringLiteral("差分常规脉冲伏安法"), QStringLiteral("DNPV"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("差分常规脉冲伏安"), 11, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-011"), QStringLiteral("方波伏安法"), QStringLiteral("SWV"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("方波伏安扫描"), 9, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-012"), QStringLiteral("多电位阶跃方法"), QStringLiteral("STEP"),
                   QStringLiteral("阶跃法"), QStringLiteral("system"),
                   QStringLiteral("多电位阶跃"), 10, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-013"), QStringLiteral("计时电位法"), QStringLiteral("CP"),
                   QStringLiteral("计时法"), QStringLiteral("system"),
                   QStringLiteral("计时电位测试"), 6, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-014"), QStringLiteral("电流扫描计时电位法"), QStringLiteral("CPCR"),
                   QStringLiteral("计时法"), QStringLiteral("system"),
                   QStringLiteral("电流扫描计时电位"), 8, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-015"), QStringLiteral("多电流阶跃法"), QStringLiteral("ISTEP"),
                   QStringLiteral("阶跃法"), QStringLiteral("system"),
                   QStringLiteral("多电流阶跃"), 10, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-016"), QStringLiteral("电流 - 时间曲线"), QStringLiteral("i-t"),
                   QStringLiteral("计时法"), QStringLiteral("system"),
                   QStringLiteral("电流时间曲线"), 5, QStringLiteral("activity")),
        makeMethod(QStringLiteral("SYS-017"), QStringLiteral("差分脉冲电流检测"), QStringLiteral("DPA"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("差分脉冲电流检测"), 12, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-018"), QStringLiteral("双差分脉冲电流检测"), QStringLiteral("DDPA"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("双差分脉冲电流检测"), 13, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-019"), QStringLiteral("三脉冲电流检测"), QStringLiteral("TPA"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("三脉冲电流检测"), 14, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-020"), QStringLiteral("积分脉冲电流检测"), QStringLiteral("IPAD"),
                   QStringLiteral("脉冲法"), QStringLiteral("system"),
                   QStringLiteral("积分脉冲电流检测"), 13, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-021"), QStringLiteral("控制电位电解库仑法"), QStringLiteral("BE"),
                   QStringLiteral("库仑法"), QStringLiteral("system"),
                   QStringLiteral("控制电位电解库仑"), 8, QStringLiteral("database")),
        makeMethod(QStringLiteral("SYS-022"), QStringLiteral("扫描 - 阶跃混合方法"), QStringLiteral("SSF"),
                   QStringLiteral("阶跃法"), QStringLiteral("system"),
                   QStringLiteral("扫描阶跃混合方法"), 9, QStringLiteral("zap")),
        makeMethod(QStringLiteral("SYS-023"), QStringLiteral("开路电压 - 时间曲线"), QStringLiteral("OCPT"),
                   QStringLiteral("计时法"), QStringLiteral("system"),
                   QStringLiteral("开路电压时间曲线"), 4, QStringLiteral("activity")),
        makeMethod(QStringLiteral("SYS-024"), QStringLiteral("交流（含相敏）伏安法"), QStringLiteral("ACV"),
                   QStringLiteral("交流法"), QStringLiteral("system"),
                   QStringLiteral("交流含相敏伏安"), 10, QStringLiteral("barChart3")),
        makeMethod(QStringLiteral("SYS-025"), QStringLiteral("二次谐波交流（含相敏）伏安法"), QStringLiteral("SHACV"),
                   QStringLiteral("交流法"), QStringLiteral("system"),
                   QStringLiteral("二次谐波交流伏安"), 12, QStringLiteral("barChart3")),
        makeMethod(QStringLiteral("SYS-026"), QStringLiteral("傅里叶变换交流伏安法"), QStringLiteral("FTACV"),
                   QStringLiteral("交流法"), QStringLiteral("system"),
                   QStringLiteral("傅里叶变换交流伏安"), 11, QStringLiteral("barChart3")),
        makeMethod(QStringLiteral("SYS-027"), QStringLiteral("交流阻抗测量"), QStringLiteral("IMP"),
                   QStringLiteral("阻抗法"), QStringLiteral("system"),
                   QStringLiteral("交流阻抗谱测试"), 10, QStringLiteral("barChart3")),
        makeMethod(QStringLiteral("SYS-028"), QStringLiteral("交流阻抗 - 时间分析"), QStringLiteral("IMPT"),
                   QStringLiteral("阻抗法"), QStringLiteral("system"),
                   QStringLiteral("交流阻抗时间分析"), 12, QStringLiteral("barChart3")),
        makeMethod(QStringLiteral("SYS-029"), QStringLiteral("交流阻抗 - 电位测量"), QStringLiteral("IMPE"),
                   QStringLiteral("阻抗法"), QStringLiteral("system"),
                   QStringLiteral("交流阻抗电位测量"), 13, QStringLiteral("barChart3")),
        makeMethod(QStringLiteral("SYS-030"), QStringLiteral("流体力学调制伏安法"), QStringLiteral("HMV"),
                   QStringLiteral("伏安法"), QStringLiteral("system"),
                   QStringLiteral("流体力学调制伏安"), 10, QStringLiteral("msTune")),
        makeMethod(QStringLiteral("SYS-031"), QStringLiteral("电化学噪声测量"), QStringLiteral("ECN"),
                   QStringLiteral("噪声法"), QStringLiteral("system"),
                   QStringLiteral("电化学噪声测量"), 6, QStringLiteral("activity")),
    };
}

bool MethodLibraryStore::matchesSearch(const QVariantMap &method, const QString &query) const
{
    if (query.trimmed().isEmpty())
        return true;
    const auto q = query.trimmed().toLower();
    return method.value(QStringLiteral("name")).toString().toLower().contains(q)
           || method.value(QStringLiteral("nameEn")).toString().toLower().contains(q);
}

QVariantList MethodLibraryStore::filteredMethods(const QString &searchQuery,
                                                 const QString &category,
                                                 const QString &viewMode) const
{
    QVariantList all = systemMethods();
    for (const auto &item : m_customMethods)
        all.append(item);

    QVariantList result;
    for (const auto &entry : all) {
        const auto method = entry.toMap();
        if (!matchesSearch(method, searchQuery))
            continue;

        const auto cat = method.value(QStringLiteral("category")).toString();
        if (category != QStringLiteral("all") && cat != category)
            continue;

        const auto id = method.value(QStringLiteral("id")).toString();
        const auto type = method.value(QStringLiteral("type")).toString();
        if (viewMode == QStringLiteral("favorites")) {
            if (!m_favorites.contains(id))
                continue;
        } else if (viewMode == QStringLiteral("system") || viewMode == QStringLiteral("custom")) {
            if (type != viewMode)
                continue;
        }

        result.append(method);
    }
    return result;
}

QVariantMap MethodLibraryStore::methodById(const QString &id) const
{
    for (const auto &entry : systemMethods()) {
        const auto method = entry.toMap();
        if (method.value(QStringLiteral("id")).toString() == id)
            return method;
    }
    for (const auto &entry : m_customMethods) {
        const auto method = entry.toMap();
        if (method.value(QStringLiteral("id")).toString() == id)
            return method;
    }
    return {};
}

bool MethodLibraryStore::isFavorite(const QString &id) const
{
    return m_favorites.contains(id);
}

void MethodLibraryStore::toggleFavorite(const QString &id)
{
    if (m_favorites.contains(id))
        m_favorites.removeAll(id);
    else
        m_favorites.append(id);
    persistFavorites();
    emit favoritesChanged();
}

void MethodLibraryStore::setViewModeFavorites()
{
    // Reserved for future analytics hooks.
}

bool MethodLibraryStore::createCustomMethod(const QString &baseMethodId,
                                            const QString &name,
                                            const QString &nameEn)
{
    const auto base = methodById(baseMethodId);
    if (base.isEmpty() || name.trimmed().isEmpty())
        return false;

    auto custom = base;
    custom.insert(QStringLiteral("id"),
                  QStringLiteral("USR-%1").arg(QDateTime::currentMSecsSinceEpoch()));
    custom.insert(QStringLiteral("name"), name.trimmed());
    custom.insert(QStringLiteral("nameEn"),
                  nameEn.trimmed().isEmpty() ? base.value(QStringLiteral("nameEn")).toString()
                                             : nameEn.trimmed());
    custom.insert(QStringLiteral("type"), QStringLiteral("custom"));
    custom.insert(QStringLiteral("category"), QStringLiteral("自定义"));
    custom.insert(QStringLiteral("icon"), QStringLiteral("star"));
    custom.insert(QStringLiteral("createdBy"), QStringLiteral("当前用户"));
    custom.insert(QStringLiteral("lastModified"), QDate::currentDate().toString(Qt::ISODate));

    m_customMethods.append(custom);
    persistCustomMethods();
    emit customMethodsChanged();
    return true;
}

bool MethodLibraryStore::deleteCustomMethod(const QString &id)
{
    for (int i = 0; i < m_customMethods.size(); ++i) {
        const auto method = m_customMethods.at(i).toMap();
        if (method.value(QStringLiteral("id")).toString() != id)
            continue;
        if (method.value(QStringLiteral("type")).toString() != QStringLiteral("custom"))
            return false;
        m_customMethods.removeAt(i);
        if (m_favorites.contains(id)) {
            m_favorites.removeAll(id);
            persistFavorites();
            emit favoritesChanged();
        }
        persistCustomMethods();
        emit customMethodsChanged();
        return true;
    }
    return false;
}

QVariantMap MethodLibraryStore::copyCustomMethod(const QString &id)
{
    const auto source = methodById(id);
    if (source.isEmpty())
        return {};

    auto copy = source;
    copy.insert(QStringLiteral("id"),
                QStringLiteral("USR-%1").arg(QDateTime::currentMSecsSinceEpoch()));
    copy.insert(QStringLiteral("name"), source.value(QStringLiteral("name")).toString() + QStringLiteral(" (副本)"));
    copy.insert(QStringLiteral("type"), QStringLiteral("custom"));
    copy.insert(QStringLiteral("category"), QStringLiteral("自定义"));
    copy.insert(QStringLiteral("icon"), QStringLiteral("star"));
    copy.insert(QStringLiteral("createdBy"), QStringLiteral("当前用户"));
    copy.insert(QStringLiteral("lastModified"), QDate::currentDate().toString(Qt::ISODate));

    m_customMethods.append(copy);
    persistCustomMethods();
    emit customMethodsChanged();
    return copy;
}

QVariantList MethodLibraryStore::parameterConfig(const QString &methodId,
                                                 const QString &methodNameEn) const
{
    Q_UNUSED(methodId)
    if (methodNameEn == QStringLiteral("CV") || methodId == QStringLiteral("SYS-001")) {
        return QVariantList{
            QVariantMap{{QStringLiteral("name"), QStringLiteral("初始电位 (V)")},
                        {QStringLiteral("range"), QStringLiteral("-10~10")},
                        {QStringLiteral("description"), QStringLiteral("起始电压")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 0}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("上限电位 (V)")},
                        {QStringLiteral("range"), QStringLiteral("-10~10")},
                        {QStringLiteral("description"), QStringLiteral("电位扫描上限")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 1}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("下限电位 (V)")},
                        {QStringLiteral("range"), QStringLiteral("-10~10")},
                        {QStringLiteral("description"), QStringLiteral("电位扫描下限")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), -1}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("初始方向")},
                        {QStringLiteral("range"), QStringLiteral("正向/反向")},
                        {QStringLiteral("description"), QStringLiteral("初始扫描方向")},
                        {QStringLiteral("type"), QStringLiteral("select")},
                        {QStringLiteral("options"), QStringList{QStringLiteral("正向"), QStringLiteral("反向")}},
                        {QStringLiteral("defaultValue"), QStringLiteral("正向")}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("扫描速率 (V/s)")},
                        {QStringLiteral("range"), QStringLiteral("1e-6 - 10000")},
                        {QStringLiteral("description"), QStringLiteral("电位扫描速率")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 0.05}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("扫描段数")},
                        {QStringLiteral("range"), QStringLiteral("1 - 1000000")},
                        {QStringLiteral("description"), QStringLiteral("扫描段数（每段为半周期）")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 2}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("采样间隔 (V)")},
                        {QStringLiteral("range"), QStringLiteral("0.001 - 0.064")},
                        {QStringLiteral("description"), QStringLiteral("数据采样间隔")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 0.001}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("静置时间 (秒)")},
                        {QStringLiteral("range"), QStringLiteral("0 - 100000")},
                        {QStringLiteral("description"), QStringLiteral("电位扫描前静置时间")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 2}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("灵敏度 (A/V)")},
                        {QStringLiteral("range"), QStringLiteral("1e-12 - 0.1")},
                        {QStringLiteral("description"), QStringLiteral("灵敏度量程")},
                        {QStringLiteral("type"), QStringLiteral("number")},
                        {QStringLiteral("defaultValue"), 0.001}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("自动灵敏度")},
                        {QStringLiteral("range"), QStringLiteral("勾选/取消")},
                        {QStringLiteral("description"), QStringLiteral("运行中自动切换灵敏度")},
                        {QStringLiteral("type"), QStringLiteral("checkbox")},
                        {QStringLiteral("defaultValue"), true}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("启用终止电位")},
                        {QStringLiteral("range"), QStringLiteral("勾选/取消")},
                        {QStringLiteral("description"), QStringLiteral("允许扫描终止于最终电位")},
                        {QStringLiteral("type"), QStringLiteral("checkbox")},
                        {QStringLiteral("defaultValue"), false}},
            QVariantMap{{QStringLiteral("name"), QStringLiteral("辅助信号记录")},
                        {QStringLiteral("range"), QStringLiteral("勾选/取消")},
                        {QStringLiteral("description"), QStringLiteral("记录外部信号")},
                        {QStringLiteral("type"), QStringLiteral("checkbox")},
                        {QStringLiteral("defaultValue"), false},
                        {QStringLiteral("highlight"), true}},
        };
    }

    return QVariantList{
        QVariantMap{{QStringLiteral("name"), QStringLiteral("参数1")},
                    {QStringLiteral("range"), QStringLiteral("0~100")},
                    {QStringLiteral("description"), QStringLiteral("参数说明1")},
                    {QStringLiteral("type"), QStringLiteral("number")},
                    {QStringLiteral("defaultValue"), 0}},
        QVariantMap{{QStringLiteral("name"), QStringLiteral("参数2")},
                    {QStringLiteral("range"), QStringLiteral("0~100")},
                    {QStringLiteral("description"), QStringLiteral("参数说明2")},
                    {QStringLiteral("type"), QStringLiteral("number")},
                    {QStringLiteral("defaultValue"), 0}},
        QVariantMap{{QStringLiteral("name"), QStringLiteral("参数3")},
                    {QStringLiteral("range"), QStringLiteral("选项1/选项2")},
                    {QStringLiteral("description"), QStringLiteral("参数说明3")},
                    {QStringLiteral("type"), QStringLiteral("select")},
                    {QStringLiteral("options"), QStringList{QStringLiteral("选项1"), QStringLiteral("选项2")}},
                    {QStringLiteral("defaultValue"), QStringLiteral("选项1")}},
    };
}

void MethodLibraryStore::persistCustomMethods()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    QJsonArray arr;
    for (const auto &entry : m_customMethods)
        arr.append(methodToJson(entry.toMap()));
    settings.setValue(QStringLiteral("method_library/custom_methods"),
                      QString::fromUtf8(QJsonDocument(arr).toJson(QJsonDocument::Compact)));
}

void MethodLibraryStore::persistFavorites()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    settings.setValue(QStringLiteral("method_library/favorites"), m_favorites);
}

void MethodLibraryStore::loadPersistedData()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);

    const auto fav = settings.value(QStringLiteral("method_library/favorites")).toStringList();
    if (!fav.isEmpty())
        m_favorites = fav;

    const auto raw = settings.value(QStringLiteral("method_library/custom_methods")).toString();
    if (raw.isEmpty())
        return;

    const auto doc = QJsonDocument::fromJson(raw.toUtf8());
    if (!doc.isArray())
        return;

    m_customMethods.clear();
    const auto arr = doc.array();
    for (const auto &value : arr)
        m_customMethods.append(methodFromJson(value.toObject()));
}

} // namespace Ms
