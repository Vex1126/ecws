#include "MethodLibraryStore.h"
#include "MethodLibraryDatabase.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDateTime>
#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QLoggingCategory>
#include <QtCore/QSettings>
#include <QtCore/QStandardPaths>
#include <QtCore/QUrl>
#include <QtQml/QQmlEngine>
#include <QQmlEngine>
#include <QJSEngine>

Q_LOGGING_CATEGORY(mlStoreLog, "method.library.store")

namespace Ms {

namespace {

QVariantMap methodFromJson(const QJsonObject &obj)
{
    QVariantMap m;
    for (auto it = obj.begin(); it != obj.end(); ++it)
        m.insert(it.key(), it.value().toVariant());
    return m;
}

} // namespace

MethodLibraryStore::~MethodLibraryStore() = default;

MethodLibraryStore::MethodLibraryStore(QObject *parent)
    : QObject(parent)
{
    if (!ensureDatabase()) {
        qCWarning(mlStoreLog) << "Using in-memory fallback for custom methods and favorites";
        m_favorites = QStringList{QStringLiteral("SYS-001"),
                                  QStringLiteral("SYS-014"),
                                  QStringLiteral("SYS-027")};
        m_customMethods = fallbackCustomMethods();
        return;
    }

    migrateFromQSettingsIfNeeded();
    reloadFavoritesFromDatabase();
    reloadCustomMethodsFromDatabase();

    if (m_favorites.isEmpty())
        seedDefaultFavorites();
    if (m_customMethods.isEmpty())
        seedDemoCustomMethods();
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
    m.insert(QStringLiteral("diagramId"), diagramIdForNameEn(nameEn));
    return m;
}

QString MethodLibraryStore::diagramIdForNameEn(const QString &nameEn) const
{
    const auto trimmed = nameEn.trimmed();
    if (trimmed.isEmpty())
        return QString();
    return trimmed.toLower().replace(QLatin1Char('-'), QLatin1Char('_'));
}

QString MethodLibraryStore::diagramUrl(const QString &diagramId) const
{
    if (diagramId.trimmed().isEmpty())
        return QString();

    const QString id = diagramId.trimmed();
    const QString relDir = QStringLiteral("Ms/MethodLibrary/assets/diagrams/");
    const QString binDir = QDir(QCoreApplication::applicationDirPath()).filePath(relDir);
    const QString qrcPrefix = QStringLiteral("qrc:/qt/qml/Ms/MethodLibrary/assets/diagrams/");

    const QString fileName = id + QStringLiteral(".png");
    const QString deployed = QDir(binDir).filePath(fileName);
    if (QFile::exists(deployed))
        return QUrl::fromLocalFile(deployed).toString();

    return qrcPrefix + fileName;
}

bool MethodLibraryStore::ensureDatabase() const
{
    if (m_databaseReady)
        return m_database && m_database->isOpen();

    m_databaseReady = true;
    if (!m_database)
        m_database = std::make_unique<MethodLibraryDatabase>();

    const QString bundlePath = QDir(QCoreApplication::applicationDirPath())
                                   .filePath(QStringLiteral("db/method_library.db"));
    if (!m_database->openUserDatabase(bundlePath)) {
        qCWarning(mlStoreLog) << "Method library database unavailable:" << m_database->lastError();
        return false;
    }
    return true;
}

QString MethodLibraryStore::resolveMethodCode(const QString &methodId,
                                              const QString &methodNameEn) const
{
    const auto id = methodId.trimmed();
    if (ensureDatabase() && !id.isEmpty()) {
        if (id.startsWith(QStringLiteral("USR-"), Qt::CaseInsensitive)) {
            const auto code = m_database->methodCodeForUserUid(id);
            if (!code.isEmpty() && code != QStringLiteral("CUSTOM"))
                return code.toUpper();
        } else {
            const auto code = m_database->methodCodeForUid(id);
            if (!code.isEmpty())
                return code.toUpper();
        }
    }

    const auto nameEn = methodNameEn.trimmed();
    if (!nameEn.isEmpty() && !nameEn.contains(QLatin1Char(' ')))
        return nameEn.toUpper();

    return {};
}

void MethodLibraryStore::reloadCustomMethodsFromDatabase()
{
    if (!ensureDatabase())
        return;
    m_customMethods = m_database->loadCustomMethodCards(QString::fromUtf8(kDefaultUserId));
}

void MethodLibraryStore::reloadFavoritesFromDatabase()
{
    if (!ensureDatabase())
        return;
    m_favorites = m_database->loadFavorites(QString::fromUtf8(kDefaultUserId));
}

void MethodLibraryStore::migrateFromQSettingsIfNeeded()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);

    bool migrated = false;

    const auto raw = settings.value(QStringLiteral("method_library/custom_methods")).toString();
    if (!raw.isEmpty()) {
        const auto doc = QJsonDocument::fromJson(raw.toUtf8());
        if (doc.isArray()) {
            for (const auto &value : doc.array()) {
                const auto method = methodFromJson(value.toObject());
                const auto uid = method.value(QStringLiteral("id")).toString().trimmed();
                if (uid.isEmpty() || m_database->userMethodExists(uid))
                    continue;

                qint64 sourceId = 0;
                const auto methodCode = method.value(QStringLiteral("methodCode")).toString();
                if (!methodCode.isEmpty())
                    sourceId = m_database->systemMethodIdForCode(methodCode);

                const auto creator = method.value(QStringLiteral("createdBy")).toString();
                m_database->insertUserMethod(
                    uid,
                    method.value(QStringLiteral("name")).toString(),
                    method.value(QStringLiteral("nameEn")).toString(),
                    method.value(QStringLiteral("description")).toString(),
                    method.value(QStringLiteral("parameters")).toInt(),
                    sourceId,
                    creator.isEmpty() ? QStringLiteral("当前用户") : creator,
                    QString::fromUtf8(kDefaultUserId));
                migrated = true;
            }
        }
        settings.remove(QStringLiteral("method_library/custom_methods"));
    }

    const auto fav = settings.value(QStringLiteral("method_library/favorites")).toStringList();
    if (!fav.isEmpty()) {
        for (const auto &ref : fav)
            m_database->setFavorite(ref, true, QString::fromUtf8(kDefaultUserId));
        settings.remove(QStringLiteral("method_library/favorites"));
        migrated = true;
    }

    if (migrated)
        qCInfo(mlStoreLog) << "Migrated method library data from QSettings to database";
}

void MethodLibraryStore::seedDefaultFavorites()
{
    const QStringList defaults{QStringLiteral("SYS-001"),
                               QStringLiteral("SYS-014"),
                               QStringLiteral("SYS-027")};
    for (const auto &ref : defaults)
        m_database->setFavorite(ref, true, QString::fromUtf8(kDefaultUserId));
    reloadFavoritesFromDatabase();
}

void MethodLibraryStore::seedDemoCustomMethods()
{
    struct DemoRow {
        const char *uid;
        const char *name;
        const char *nameEn;
        const char *description;
        int parameters;
        const char *sourceSys;
        const char *creator;
    };

    static const DemoRow demos[] = {
        { "USR-001", "锂电池快速筛选", "Li-Battery Quick Screen",
          "基于CV+EIS的快速筛选流程", 16, "SYS-001", "张研究员" },
        { "USR-002", "腐蚀评估组合", "Corrosion Assessment",
          "Tafel+EIS腐蚀测试", 14, "SYS-003", "李工程师" },
        { "USR-003", "传感器性能测试", "Sensor Performance",
          "DPV+计时电流组合", 12, "SYS-008", "王博士" },
    };

    for (const auto &row : demos) {
        if (m_database->userMethodExists(QString::fromUtf8(row.uid)))
            continue;
        const qint64 sourceId = m_database->systemMethodIdForUid(QString::fromUtf8(row.sourceSys));
        m_database->insertUserMethod(QString::fromUtf8(row.uid),
                                     QString::fromUtf8(row.name),
                                     QString::fromUtf8(row.nameEn),
                                     QString::fromUtf8(row.description),
                                     row.parameters,
                                     sourceId,
                                     QString::fromUtf8(row.creator),
                                     QString::fromUtf8(kDefaultUserId));
    }
    reloadCustomMethodsFromDatabase();
}

qint64 MethodLibraryStore::resolveSourceMethodId(const QVariantMap &method) const
{
    if (!ensureDatabase())
        return 0;

    const auto id = method.value(QStringLiteral("id")).toString();
    if (id.startsWith(QStringLiteral("SYS-"), Qt::CaseInsensitive))
        return m_database->systemMethodIdForUid(id);
    if (id.startsWith(QStringLiteral("USR-"), Qt::CaseInsensitive))
        return m_database->userMethodSourceIdForUid(id);
    return 0;
}

QVariantList MethodLibraryStore::fallbackCustomMethods() const
{
    return QVariantList{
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
}

void MethodLibraryStore::ensureSystemMethodsLoaded() const
{
    if (m_systemMethodsLoaded)
        return;
    m_systemMethodsLoaded = true;

    if (ensureDatabase()) {
        m_systemMethodsCache = m_database->loadSystemMethodCards();
        if (!m_systemMethodsCache.isEmpty()) {
            qCInfo(mlStoreLog) << "Loaded" << m_systemMethodsCache.size()
                               << "system methods from database";
            return;
        }
        qCWarning(mlStoreLog) << "No system methods in database, using fallback list";
    }

    m_systemMethodsCache = fallbackSystemMethods();
}

int MethodLibraryStore::systemMethodCount() const
{
    return systemMethods().size();
}

QVariantList MethodLibraryStore::systemMethods() const
{
    ensureSystemMethodsLoaded();
    return m_systemMethodsCache;
}

QVariantList MethodLibraryStore::fallbackSystemMethods() const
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
           || method.value(QStringLiteral("nameEn")).toString().toLower().contains(q)
           || method.value(QStringLiteral("methodCode")).toString().toLower().contains(q);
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
    const auto ref = id.trimmed();
    if (ref.isEmpty())
        return;

    const bool favorited = !m_favorites.contains(ref);
    if (ensureDatabase())
        m_database->setFavorite(ref, favorited, QString::fromUtf8(kDefaultUserId));

    if (favorited)
        m_favorites.append(ref);
    else
        m_favorites.removeAll(ref);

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
    if (base.isEmpty() || name.trimmed().isEmpty() || !ensureDatabase())
        return false;

    const qint64 sourceId = resolveSourceMethodId(base);
    const auto newId = QStringLiteral("USR-%1").arg(QDateTime::currentMSecsSinceEpoch());
    const auto nameEnFinal = nameEn.trimmed().isEmpty()
                                 ? base.value(QStringLiteral("nameEn")).toString()
                                 : nameEn.trimmed();

    if (!m_database->insertUserMethod(newId,
                                      name.trimmed(),
                                      nameEnFinal,
                                      base.value(QStringLiteral("description")).toString(),
                                      base.value(QStringLiteral("parameters")).toInt(),
                                      sourceId,
                                      QStringLiteral("当前用户"),
                                      QString::fromUtf8(kDefaultUserId)))
        return false;

    reloadCustomMethodsFromDatabase();
    emit customMethodsChanged();
    return true;
}

bool MethodLibraryStore::deleteCustomMethod(const QString &id)
{
    const auto method = methodById(id);
    if (method.isEmpty()
        || method.value(QStringLiteral("type")).toString() != QStringLiteral("custom")
        || !ensureDatabase())
        return false;

    if (!m_database->softDeleteUserMethod(id, QString::fromUtf8(kDefaultUserId)))
        return false;

    if (m_favorites.contains(id)) {
        m_database->setFavorite(id, false, QString::fromUtf8(kDefaultUserId));
        m_favorites.removeAll(id);
        emit favoritesChanged();
    }

    reloadCustomMethodsFromDatabase();
    emit customMethodsChanged();
    return true;
}

QVariantMap MethodLibraryStore::copyCustomMethod(const QString &id)
{
    const auto source = methodById(id);
    if (source.isEmpty() || !ensureDatabase())
        return {};

    const qint64 sourceMethodId = resolveSourceMethodId(source);
    const auto newId = QStringLiteral("USR-%1").arg(QDateTime::currentMSecsSinceEpoch());
    const auto copyName = source.value(QStringLiteral("name")).toString() + QStringLiteral(" (副本)");

    if (!m_database->insertUserMethod(newId,
                                      copyName,
                                      source.value(QStringLiteral("nameEn")).toString(),
                                      source.value(QStringLiteral("description")).toString(),
                                      source.value(QStringLiteral("parameters")).toInt(),
                                      sourceMethodId,
                                      QStringLiteral("当前用户"),
                                      QString::fromUtf8(kDefaultUserId)))
        return {};

    reloadCustomMethodsFromDatabase();
    emit customMethodsChanged();
    return methodById(newId);
}

QVariantList MethodLibraryStore::fallbackParameterConfig(const QString &methodId,
                                                         const QString &methodNameEn) const
{
    if (methodNameEn.compare(QStringLiteral("CV"), Qt::CaseInsensitive) == 0
        || methodId == QStringLiteral("SYS-001")) {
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
                        {QStringLiteral("validateMessage"), QStringLiteral("请输入正整数")},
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
                        {QStringLiteral("defaultValue"), false}},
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

QVariantList MethodLibraryStore::parameterConfig(const QString &methodId,
                                                 const QString &methodNameEn) const
{
    const auto methodCode = resolveMethodCode(methodId, methodNameEn);
    if (ensureDatabase() && !methodCode.isEmpty()) {
        const auto rows = m_database->loadParameterConfig(methodCode);
        if (!rows.isEmpty())
            return rows;
        qCWarning(mlStoreLog) << "No DB params for method" << methodCode << ", using fallback";
    }

    return fallbackParameterConfig(methodId, methodNameEn);
}

namespace {

QVariant normalizeParamValueForValidation(const QVariant &raw, const QString &uiType)
{
    if (uiType == QStringLiteral("checkbox"))
        return raw.toBool() || raw.toInt() == 1 ? 1 : 0;
    return raw;
}

QVariant parseStoredParamValue(const QString &raw, const QVariantMap &paramDef)
{
    const auto type = paramDef.value(QStringLiteral("type")).toString();
    if (type == QStringLiteral("checkbox"))
        return raw == QStringLiteral("1")
               || raw.compare(QStringLiteral("true"), Qt::CaseInsensitive) == 0;
    if (type == QStringLiteral("number")) {
        bool ok = false;
        const double n = raw.toDouble(&ok);
        return ok ? QVariant(n) : QVariant(raw);
    }
    if (type == QStringLiteral("select")) {
        const auto entries = paramDef.value(QStringLiteral("optionEntries")).toList();
        for (const auto &entry : entries) {
            const auto map = entry.toMap();
            if (map.value(QStringLiteral("value")).toString() == raw)
                return map.value(QStringLiteral("label"));
        }
    }
    return raw;
}

} // namespace

QVariantMap MethodLibraryStore::buildParamMaps(const QVariantList &config,
                                               const QVariantMap &paramValuesByName,
                                               QVariantMap *valuesByCodeOut) const
{
    QVariantMap nameByCode;
    if (!valuesByCodeOut)
        return nameByCode;

    valuesByCodeOut->clear();
    for (const auto &entry : config) {
        const auto param = entry.toMap();
        const auto name = param.value(QStringLiteral("name")).toString();
        const auto code = param.value(QStringLiteral("code")).toString();
        if (name.isEmpty() || code.isEmpty())
            continue;

        nameByCode.insert(code, name);
        QVariant raw = paramValuesByName.value(name);
        const auto type = param.value(QStringLiteral("type")).toString();
        if (type == QStringLiteral("select")) {
            const auto entries = param.value(QStringLiteral("optionEntries")).toList();
            for (const auto &optionEntry : entries) {
                const auto optionMap = optionEntry.toMap();
                if (optionMap.value(QStringLiteral("label")).toString() == raw.toString()) {
                    raw = optionMap.value(QStringLiteral("value"));
                    break;
                }
            }
        }
        valuesByCodeOut->insert(code, normalizeParamValueForValidation(raw, type));
    }
    return nameByCode;
}

QVariantMap MethodLibraryStore::enrichValidationResult(const QVariantList &config,
                                                     const QVariantMap &validation) const
{
    QVariantMap result;
    result.insert(QStringLiteral("ok"), validation.value(QStringLiteral("ok")).toBool());
    result.insert(QStringLiteral("message"), validation.value(QStringLiteral("message")));

    QVariantMap nameByCode;
    for (const auto &entry : config) {
        const auto param = entry.toMap();
        const auto name = param.value(QStringLiteral("name")).toString();
        const auto code = param.value(QStringLiteral("code")).toString();
        if (!name.isEmpty() && !code.isEmpty())
            nameByCode.insert(code, name);
    }

    QVariantList enrichedErrors;
    QStringList lines;
    for (const auto &entry : validation.value(QStringLiteral("errors")).toList()) {
        auto err = entry.toMap();
        const auto code = err.value(QStringLiteral("paramCode")).toString();
        if (err.value(QStringLiteral("paramName")).toString().isEmpty() && nameByCode.contains(code))
            err.insert(QStringLiteral("paramName"), nameByCode.value(code));

        const auto paramName = err.value(QStringLiteral("paramName")).toString();
        const auto message = err.value(QStringLiteral("message")).toString();
        if (!paramName.isEmpty() && !message.isEmpty())
            lines.append(QStringLiteral("%1：%2").arg(paramName, message));
        else if (!message.isEmpty())
            lines.append(message);
        else if (!paramName.isEmpty())
            lines.append(paramName);
        enrichedErrors.append(err);
    }

    if (!enrichedErrors.isEmpty()) {
        result.insert(QStringLiteral("ok"), false);
        result.insert(QStringLiteral("errors"), enrichedErrors);
        result.insert(QStringLiteral("message"),
                      lines.isEmpty() ? QStringLiteral("参数校验失败") : lines.join(QStringLiteral("\n")));
    } else if (!result.contains(QStringLiteral("message"))
               || result.value(QStringLiteral("message")).toString().isEmpty()) {
        result.insert(QStringLiteral("message"), QString());
    }

    return result;
}

QVariantMap MethodLibraryStore::defaultParamValues(const QString &methodId,
                                                   const QString &methodNameEn) const
{
    QVariantMap values;
    const auto config = parameterConfig(methodId, methodNameEn);
    const auto saved = savedParamValues(methodId, methodNameEn);
    for (const auto &entry : config) {
        const auto param = entry.toMap();
        const auto name = param.value(QStringLiteral("name")).toString();
        if (name.isEmpty())
            continue;
        if (saved.contains(name))
            values.insert(name, saved.value(name));
        else
            values.insert(name, param.value(QStringLiteral("defaultValue")));
    }
    return values;
}

QVariantMap MethodLibraryStore::validateMethodParameters(const QString &methodId,
                                                         const QString &methodNameEn,
                                                         const QVariantMap &paramValuesByName) const
{
    QVariantMap result;
    result.insert(QStringLiteral("ok"), false);
    result.insert(QStringLiteral("errors"), QVariantList{});
    result.insert(QStringLiteral("message"), QString());

    const auto config = parameterConfig(methodId, methodNameEn);
    QVariantMap valuesByCode;
    buildParamMaps(config, paramValuesByName, &valuesByCode);
    const auto methodCode = resolveMethodCode(methodId, methodNameEn);

    if (!ensureDatabase() || methodCode.isEmpty()) {
        result.insert(QStringLiteral("message"), QStringLiteral("数据库不可用或方法无效"));
        return result;
    }

    const auto validation = m_database->validateMethodParameters(methodCode, valuesByCode);
    result = enrichValidationResult(config, validation);
    if (result.value(QStringLiteral("ok")).toBool())
        result.insert(QStringLiteral("message"), QString());
    return result;
}

QVariantMap MethodLibraryStore::savedParamValues(const QString &methodId,
                                                const QString &methodNameEn) const
{
    QVariantMap out;
    if (!methodId.startsWith(QStringLiteral("USR-"), Qt::CaseInsensitive) || !ensureDatabase())
        return out;

    const auto config = parameterConfig(methodId, methodNameEn);
    const auto savedByCode = m_database->loadUserMethodParamValues(methodId,
                                                                   QString::fromUtf8(kDefaultUserId));
    for (const auto &entry : config) {
        const auto param = entry.toMap();
        const auto name = param.value(QStringLiteral("name")).toString();
        const auto code = param.value(QStringLiteral("code")).toString();
        if (name.isEmpty() || code.isEmpty() || !savedByCode.contains(code))
            continue;
        out.insert(name, parseStoredParamValue(savedByCode.value(code).toString(), param));
    }
    return out;
}

QVariantMap MethodLibraryStore::saveMethodParameters(const QString &methodId,
                                                     const QString &methodNameEn,
                                                     const QVariantMap &paramValuesByName)
{
    QVariantMap result;
    result.insert(QStringLiteral("ok"), false);
    result.insert(QStringLiteral("errors"), QVariantList{});
    result.insert(QStringLiteral("message"), QString());

    const auto config = parameterConfig(methodId, methodNameEn);
    QVariantMap valuesByCode;
    buildParamMaps(config, paramValuesByName, &valuesByCode);
    const auto methodCode = resolveMethodCode(methodId, methodNameEn);

    if (!ensureDatabase() || methodCode.isEmpty()) {
        result.insert(QStringLiteral("message"), QStringLiteral("数据库不可用或方法无效"));
        return result;
    }

    result = validateMethodParameters(methodId, methodNameEn, paramValuesByName);
    if (!result.value(QStringLiteral("ok")).toBool())
        return result;

    if (methodId.startsWith(QStringLiteral("USR-"), Qt::CaseInsensitive)) {
        if (!m_database->saveUserMethodParamValues(methodId,
                                                   valuesByCode,
                                                   QString::fromUtf8(kDefaultUserId))) {
            result.insert(QStringLiteral("message"),
                          m_database->lastError().isEmpty()
                              ? QStringLiteral("参数保存失败")
                              : m_database->lastError());
            return result;
        }
    }

    result.insert(QStringLiteral("ok"), true);
    result.insert(QStringLiteral("message"), QStringLiteral("参数已保存"));
    return result;
}

} // namespace Ms
