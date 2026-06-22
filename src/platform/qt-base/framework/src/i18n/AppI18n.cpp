#include "AppI18n.h"
#include "db/DatabaseManager.h"
#include <QCoreApplication>
#include <QLibraryInfo>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QSettings>
#include <QStandardPaths>
#include <QTranslator>
#include <QDebug>

static QString g_startupLocaleOverride;

void AppI18n::setStartupLocaleOverride(const QString& bcp47)
{
    g_startupLocaleOverride = bcp47.trimmed();
}

QString AppI18n::startupLocaleOverride()
{
    return g_startupLocaleOverride;
}

QString AppI18n::resolvedLocale()
{
    if (!g_startupLocaleOverride.isEmpty())
        return g_startupLocaleOverride;

    const QByteArray env = qgetenv("MS_LOCALE");
    if (!env.isEmpty())
        return QString::fromLocal8Bit(env).trimmed();

    QSettings s(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation) + QStringLiteral("/Ms.ini"),
                QSettings::IniFormat);
    const QString fromIni = s.value(QStringLiteral("i18n/locale")).toString().trimmed();
    if (!fromIni.isEmpty())
        return fromIni;

    return QLocale().name();
}

void AppI18n::persistLocale(const QString& bcp47)
{
    QSettings s(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation) + QStringLiteral("/Ms.ini"),
                QSettings::IniFormat);
    s.setValue(QStringLiteral("i18n/locale"), bcp47);
    s.sync();
}

QString AppI18n::localeCodeFromUiLanguage(const QString& uiLanguageDisplay)
{
    const QString t = uiLanguageDisplay.trimmed();
    if (t.compare(QLatin1String("English"), Qt::CaseInsensitive) == 0 || t == QLatin1String("en_US"))
        return QStringLiteral("en_US");
    if (t.startsWith(QLatin1String("en"), Qt::CaseInsensitive))
        return QStringLiteral("en_US");
    // 默认简体中文
    return QStringLiteral("zh_CN");
}

QString AppI18n::uiLanguageFromLocaleCode(const QString& bcp47)
{
    const QString c = bcp47.trimmed().toLower().replace(QLatin1Char('-'), QLatin1Char('_'));
    if (c.startsWith(QLatin1String("en")))
        return QStringLiteral("English");
    return QStringLiteral("\u7b80\u4f53\u4e2d\u6587"); // 简体中文
}

static void removeOurTranslators(QCoreApplication* app)
{
    const QObjectList kids = app->children();
    for (QObject* o : kids) {
        if (qobject_cast<QTranslator*>(o)) {
            app->removeTranslator(static_cast<QTranslator*>(o));
            o->deleteLater();
        }
    }
}

void AppI18n::installTranslators(QCoreApplication* app, const QString& localeBcp47)
{
    if (!app)
        return;

    removeOurTranslators(app);

    QString code = localeBcp47.trimmed();
    if (code.isEmpty())
        code = QStringLiteral("zh_CN");
    code.replace(QLatin1Char('-'), QLatin1Char('_'));

    auto tryLoadMs = [app](const QString& c) -> bool {
        auto* tr = new QTranslator(app);
        const QString virt = QStringLiteral(":/i18n/ms_%1.qm").arg(c);
        if (tr->load(virt)) {
            app->installTranslator(tr);
            return true;
        }
        delete tr;
        return false;
    };

    if (!tryLoadMs(code)) {
        const QLocale loc(code);
        const QStringList fallbacks = {loc.name(), loc.bcp47Name().replace(QLatin1Char('-'), QLatin1Char('_')), QStringLiteral("zh_CN"), QStringLiteral("en_US")};
        for (const QString& f : fallbacks) {
            if (tryLoadMs(f))
                break;
        }
    }

    const QString qmPath = QLibraryInfo::path(QLibraryInfo::TranslationsPath);
    auto* qtBaseTr = new QTranslator(app);
    if (qtBaseTr->load(QLocale(code), QStringLiteral("qtbase"), QStringLiteral("_"), qmPath))
        app->installTranslator(qtBaseTr);
    else
        delete qtBaseTr;

    auto* qtTr = new QTranslator(app);
    if (qtTr->load(QLocale(code), QStringLiteral("qt"), QStringLiteral("_"), qmPath))
        app->installTranslator(qtTr);
    else
        delete qtTr;
}

QString AppI18n::effectiveLocaleForQtBaseDatabase(DatabaseManager* db)
{
    if (!db)
        return resolvedLocale();
    const QString loc = db->getSetting(QStringLiteral("interface.ui_locale")).trimmed();
    if (!loc.isEmpty())
        return loc;
    const QString disp = db->getSetting(QStringLiteral("interface.language")).trimmed();
    if (!disp.isEmpty())
        return localeCodeFromUiLanguage(disp);
    return resolvedLocale();
}

void AppI18n::retranslateEngine(QQmlApplicationEngine* engine)
{
    if (engine)
        engine->retranslate();
}

// ---- AppI18nController ----

AppI18nController::AppI18nController(QQmlApplicationEngine* engine, QObject* parent)
    : QObject(parent)
    , m_engine(engine)
{
}

QString AppI18nController::localeCodeFromDisplay(const QString& displayOrCode) const
{
    const QString t = displayOrCode.trimmed();
    if (t == QLatin1String("zh_CN") || t == QLatin1String("en_US"))
        return t;
    return AppI18n::localeCodeFromUiLanguage(t);
}

QString AppI18nController::uiLanguageDisplayForLocale(const QString& bcp47) const
{
    return AppI18n::uiLanguageFromLocaleCode(bcp47);
}

void AppI18nController::setUiLanguage(const QString& displayOrCode)
{
    QCoreApplication* app = QCoreApplication::instance();
    if (!app)
        return;
    const QString code = localeCodeFromDisplay(displayOrCode);
    AppI18n::persistLocale(code);
    AppI18n::installTranslators(app, code);
    AppI18n::retranslateEngine(m_engine);
}

QString AppI18nController::currentLocaleCode() const
{
    QSettings s(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation) + QStringLiteral("/Ms.ini"),
                QSettings::IniFormat);
    const QString v = s.value(QStringLiteral("i18n/locale")).toString().trimmed();
    if (!v.isEmpty())
        return v;
    return QLocale().name();
}
