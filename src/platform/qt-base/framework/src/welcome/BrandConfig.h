#ifndef BRAND_CONFIG_H
#define BRAND_CONFIG_H

#include "qtbase_export.h"
#include <QObject>
#include <QString>
#include <QColor>
#include <QUrl>
#include <QJsonObject>

class QT_BASE_EXPORT BrandConfig : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString appName READ appName NOTIFY configChanged)
    Q_PROPERTY(QString appVersion READ appVersion NOTIFY configChanged)
    Q_PROPERTY(QString companyName READ companyName NOTIFY configChanged)
    Q_PROPERTY(QString welcomeTitle READ welcomeTitle NOTIFY configChanged)
    Q_PROPERTY(QString welcomeSubtitle READ welcomeSubtitle NOTIFY configChanged)
    Q_PROPERTY(QString welcomeVersionText READ welcomeVersionText NOTIFY configChanged)
    Q_PROPERTY(QString welcomeBackgroundColor READ welcomeBackgroundColor NOTIFY configChanged)
    Q_PROPERTY(QUrl welcomeIconUrl READ welcomeIconUrl NOTIFY configChanged)
    Q_PROPERTY(QString welcomeStatusText READ welcomeStatusText WRITE setWelcomeStatusText NOTIFY welcomeStatusChanged)
    Q_PROPERTY(QUrl logoUrl READ logoUrl NOTIFY configChanged)
    Q_PROPERTY(QColor primaryColor READ primaryColor NOTIFY configChanged)
    Q_PROPERTY(QColor secondaryColor READ secondaryColor NOTIFY configChanged)
    Q_PROPERTY(QColor accentColor READ accentColor NOTIFY configChanged)
    Q_PROPERTY(QString backgroundColor READ backgroundColor NOTIFY configChanged)
    Q_PROPERTY(QString textColor READ textColor NOTIFY configChanged)
    Q_PROPERTY(QString copyrightText READ copyrightText NOTIFY configChanged)
    Q_PROPERTY(bool showWelcomePage READ showWelcomePage NOTIFY configChanged)
    Q_PROPERTY(int welcomePageDuration READ welcomePageDuration NOTIFY configChanged)
    Q_PROPERTY(QString loginTitleZh READ loginTitleZh NOTIFY configChanged)
    Q_PROPERTY(QString loginTitleEn READ loginTitleEn NOTIFY configChanged)
    Q_PROPERTY(QUrl loginIconUrl READ loginIconUrl NOTIFY configChanged)
    Q_PROPERTY(QString loginFooterLeft READ loginFooterLeft NOTIFY configChanged)
    Q_PROPERTY(QString loginFooterRight READ loginFooterRight NOTIFY configChanged)

public:
    explicit BrandConfig(QObject *parent = nullptr);

    Q_INVOKABLE bool loadFromFile(const QString& configPath = QString());
    Q_INVOKABLE bool loadFromJson(const QString& jsonString);

    QString appName() const { return m_appName; }
    QString appVersion() const { return m_appVersion; }
    QString companyName() const { return m_companyName; }
    QString welcomeTitle() const { return m_welcomeTitle; }
    QString welcomeSubtitle() const { return m_welcomeSubtitle; }
    QString welcomeVersionText() const { return m_welcomeVersionText; }
    QString welcomeBackgroundColor() const { return m_welcomeBackgroundColor; }
    QUrl welcomeIconUrl() const { return m_welcomeIconUrl; }
    QString welcomeStatusText() const { return m_welcomeStatusText; }
    void setWelcomeStatusText(const QString& text);
    QUrl logoUrl() const { return m_logoUrl; }
    QColor primaryColor() const { return m_primaryColor; }
    QColor secondaryColor() const { return m_secondaryColor; }
    QColor accentColor() const { return m_accentColor; }
    QString backgroundColor() const { return m_backgroundColor; }
    QString textColor() const { return m_textColor; }
    QString copyrightText() const { return m_copyrightText; }
    bool showWelcomePage() const { return m_showWelcomePage; }
    int welcomePageDuration() const { return m_welcomePageDuration; }
    QString loginTitleZh() const { return m_loginTitleZh; }
    QString loginTitleEn() const { return m_loginTitleEn; }
    QUrl loginIconUrl() const { return m_loginIconUrl; }
    QString loginFooterLeft() const { return m_loginFooterLeft; }
    QString loginFooterRight() const { return m_loginFooterRight; }

signals:
    void configChanged();
    void welcomeStatusChanged();

private:
    void setDefaults();
    bool parseJsonObject(const QJsonObject& json);

    QString m_appName;
    QString m_appVersion;
    QString m_companyName;
    QString m_welcomeTitle;
    QString m_welcomeSubtitle;
    QString m_welcomeVersionText;
    QString m_welcomeBackgroundColor;
    QUrl m_welcomeIconUrl;
    QString m_welcomeStatusText;
    QUrl m_logoUrl;
    QColor m_primaryColor;
    QColor m_secondaryColor;
    QColor m_accentColor;
    QString m_backgroundColor;
    QString m_textColor;
    QString m_copyrightText;
    bool m_showWelcomePage;
    int m_welcomePageDuration;
    QString m_loginTitleZh;
    QString m_loginTitleEn;
    QUrl m_loginIconUrl;
    QString m_loginFooterLeft;
    QString m_loginFooterRight;
};

#endif // BRAND_CONFIG_H
