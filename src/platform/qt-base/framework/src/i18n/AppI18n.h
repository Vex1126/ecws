#ifndef QT_BASE_APP_I18N_H
#define QT_BASE_APP_I18N_H

#include "qtbase_export.h"
#include <QObject>
#include <QString>

class QCoreApplication;
class QQmlApplicationEngine;
class DatabaseManager;

/**
 * @brief 统一安装 QTranslator、解析语言代码；翻译资源位于 :/i18n/ms_<locale>.qm
 */
class QT_BASE_EXPORT AppI18n
{
public:
    static void setStartupLocaleOverride(const QString& bcp47);
    static QString startupLocaleOverride();

    /// 环境变量 MS_LOCALE → Common/ni18n.ini → 系统区域
    static QString resolvedLocale();

    static void persistLocale(const QString& bcp47);

    /// 界面文案「简体中文」/「English」与区域码互转（与 InterfaceConfig 一致）
    static QString localeCodeFromUiLanguage(const QString& uiLanguageDisplay);
    static QString uiLanguageFromLocaleCode(const QString& bcp47);

    static void installTranslators(QCoreApplication* app, const QString& localeBcp47);

    /// 若数据库已打开，优先使用 interface.ui_locale / interface.language
    static QString effectiveLocaleForQtBaseDatabase(DatabaseManager* db);

    static void retranslateEngine(QQmlApplicationEngine* engine);
};

/**
 * @brief 供 QML 调用：运行时切换语言并触发 engine->retranslate()
 */
class QT_BASE_EXPORT AppI18nController : public QObject
{
    Q_OBJECT
public:
    explicit AppI18nController(QQmlApplicationEngine* engine, QObject* parent = nullptr);

    Q_INVOKABLE QString localeCodeFromDisplay(const QString& displayOrCode) const;
    Q_INVOKABLE QString uiLanguageDisplayForLocale(const QString& bcp47) const;
    Q_INVOKABLE void setUiLanguage(const QString& displayOrCode);
    Q_INVOKABLE QString currentLocaleCode() const;

private:
    QQmlApplicationEngine* m_engine;
};

#endif // QT_BASE_APP_I18N_H
