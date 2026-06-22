#include "BrandConfig.h"
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QDir>
#include <QCoreApplication>
#include <QJsonParseError>

#include "LoggerDll.h"

BrandConfig::BrandConfig(QObject *parent)
    : QObject(parent)
    , m_appName("Qt Base")
    , m_appVersion("1.0.0")
    , m_companyName("")
    , m_welcomeTitle("质谱仪上位机软件")
    , m_welcomeSubtitle("Inesa MS Workstation")
    , m_welcomeVersionText("版本：1.0")
    , m_welcomeBackgroundColor("#2979C2")
    , m_welcomeIconUrl()
    , m_welcomeStatusText()
    , m_logoUrl()
    , m_primaryColor("#3498db")
    , m_secondaryColor("#2ecc71")
    , m_accentColor("#e74c3c")
    , m_backgroundColor("#ffffff")
    , m_textColor("#333333")
    , m_copyrightText("")
    , m_showWelcomePage(true)
    , m_welcomePageDuration(3000)
    , m_loginTitleZh(QStringLiteral("质谱仪上位机软件"))
    , m_loginTitleEn(QStringLiteral("Inesa MS WorkStation"))
    , m_loginIconUrl()
    , m_loginFooterLeft(
          QStringLiteral("本系统操作将被审计记录 | 仅限授权人员使用"))
    , m_loginFooterRight(QStringLiteral("V1.0.0 | 2026 上海仪电科学仪器股份有限公司"))
{
    setDefaults();
}

void BrandConfig::setDefaults()
{
}

void BrandConfig::setWelcomeStatusText(const QString& text)
{
    if (m_welcomeStatusText == text)
        return;
    m_welcomeStatusText = text;
    emit welcomeStatusChanged();
}

bool BrandConfig::loadFromFile(const QString& configPath)
{
    QString filePath = configPath;

    if (filePath.isEmpty()) {
        QString appDir = QCoreApplication::applicationDirPath();
        filePath = appDir + "/config/brand-config.json";
    }

    if (!QDir::isAbsolutePath(filePath)) {
        QString appDir = QCoreApplication::applicationDirPath();
        filePath = appDir + "/" + filePath;
    }

    QFile file(filePath);
    if (!file.exists()) {
        Logger_WarnM("system", "BrandConfig", "Config file not found: %s", qPrintable(filePath));
        return false;
    }

    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        Logger_WarnM("system", "BrandConfig", "Failed to open config file: %s", qPrintable(filePath));
        return false;
    }

    QByteArray data = file.readAll();
    file.close();

    return loadFromJson(QString::fromUtf8(data));
}

bool BrandConfig::loadFromJson(const QString& jsonString)
{
    QJsonParseError error;
    QJsonDocument doc = QJsonDocument::fromJson(jsonString.toUtf8(), &error);

    if (error.error != QJsonParseError::NoError) {
        Logger_WarnM("system", "BrandConfig", "JSON parse error: %s", qPrintable(error.errorString()));
        return false;
    }

    if (!doc.isObject()) {
        Logger_WarnM("system", "BrandConfig", "JSON root is not an object");
        return false;
    }

    return parseJsonObject(doc.object());
}

bool BrandConfig::parseJsonObject(const QJsonObject& json)
{
    bool changed = false;

    if (json.contains("app")) {
        QJsonObject appObj = json["app"].toObject();
        if (appObj.contains("name")) {
            m_appName = appObj["name"].toString();
            changed = true;
        }
        if (appObj.contains("version")) {
            m_appVersion = appObj["version"].toString();
            changed = true;
        }
        if (appObj.contains("company")) {
            m_companyName = appObj["company"].toString();
            changed = true;
        }
    }

    if (json.contains("welcome")) {
        QJsonObject welcomeObj = json["welcome"].toObject();
        if (welcomeObj.contains("title")) {
            m_welcomeTitle = welcomeObj["title"].toString();
            changed = true;
        }
        if (welcomeObj.contains("subtitle")) {
            m_welcomeSubtitle = welcomeObj["subtitle"].toString();
            changed = true;
        }
        if (welcomeObj.contains("show")) {
            m_showWelcomePage = welcomeObj["show"].toBool(true);
            changed = true;
        }
        if (welcomeObj.contains("duration")) {
            m_welcomePageDuration = welcomeObj["duration"].toInt(3000);
            changed = true;
        }
        if (welcomeObj.contains("versionText")) {
            m_welcomeVersionText = welcomeObj["versionText"].toString();
            changed = true;
        }
        if (welcomeObj.contains("backgroundColor")) {
            m_welcomeBackgroundColor = welcomeObj["backgroundColor"].toString();
            changed = true;
        }
        if (welcomeObj.contains("icon")) {
            const QJsonValue iconVal = welcomeObj["icon"];
            if (iconVal.isString()) {
                const QString urlStr = iconVal.toString();
                if (urlStr.isEmpty()) {
                    m_welcomeIconUrl = QUrl();
                    changed = true;
                } else if (urlStr.startsWith(QStringLiteral("qrc:"))) {
                    m_welcomeIconUrl = QUrl(urlStr);
                    changed = true;
                } else if (QDir::isAbsolutePath(urlStr)) {
                    m_welcomeIconUrl = QUrl::fromLocalFile(urlStr);
                    changed = true;
                } else {
                    const QString appDir = QCoreApplication::applicationDirPath();
                    m_welcomeIconUrl = QUrl::fromLocalFile(QDir(appDir).filePath(urlStr));
                    changed = true;
                }
            }
        }
    }

    if (json.contains("logo")) {
        QJsonObject logoObj = json["logo"].toObject();
        if (logoObj.contains("url")) {
            QString urlStr = logoObj["url"].toString();
            if (QDir::isAbsolutePath(urlStr)) {
                m_logoUrl = QUrl::fromLocalFile(urlStr);
            } else {
                QString appDir = QCoreApplication::applicationDirPath();
                QString fullPath = appDir + "/" + urlStr;
                m_logoUrl = QUrl::fromLocalFile(fullPath);
            }
            changed = true;
        } else if (logoObj.contains("resource")) {
            QString resourcePath = logoObj["resource"].toString();
            if (!resourcePath.startsWith("qrc:")) {
                resourcePath = "qrc:" + resourcePath;
            }
            m_logoUrl = QUrl(resourcePath);
            changed = true;
        }
    }

    if (json.contains("colors")) {
        QJsonObject colorsObj = json["colors"].toObject();
        if (colorsObj.contains("primary")) {
            m_primaryColor = QColor(colorsObj["primary"].toString());
            changed = true;
        }
        if (colorsObj.contains("secondary")) {
            m_secondaryColor = QColor(colorsObj["secondary"].toString());
            changed = true;
        }
        if (colorsObj.contains("accent")) {
            m_accentColor = QColor(colorsObj["accent"].toString());
            changed = true;
        }
        if (colorsObj.contains("background")) {
            m_backgroundColor = colorsObj["background"].toString();
            changed = true;
        }
        if (colorsObj.contains("text")) {
            m_textColor = colorsObj["text"].toString();
            changed = true;
        }
    }

    if (json.contains("copyright")) {
        m_copyrightText = json["copyright"].toString();
        changed = true;
    }

    if (json.contains("login")) {
        const QJsonObject loginObj = json["login"].toObject();
        if (loginObj.contains(QStringLiteral("titleZh"))) {
            m_loginTitleZh = loginObj[QStringLiteral("titleZh")].toString();
            changed = true;
        }
        if (loginObj.contains(QStringLiteral("titleEn"))) {
            m_loginTitleEn = loginObj[QStringLiteral("titleEn")].toString();
            changed = true;
        }
        if (loginObj.contains(QStringLiteral("footerLeft"))) {
            m_loginFooterLeft = loginObj[QStringLiteral("footerLeft")].toString();
            changed = true;
        }
        if (loginObj.contains(QStringLiteral("footerRight"))) {
            m_loginFooterRight = loginObj[QStringLiteral("footerRight")].toString();
            changed = true;
        }
        if (loginObj.contains(QStringLiteral("icon"))) {
            const QJsonValue iconVal = loginObj[QStringLiteral("icon")];
            if (iconVal.isString()) {
                const QString urlStr = iconVal.toString();
                if (urlStr.isEmpty()) {
                    m_loginIconUrl = QUrl();
                    changed = true;
                } else if (urlStr.startsWith(QStringLiteral("qrc:"))) {
                    m_loginIconUrl = QUrl(urlStr);
                    changed = true;
                } else if (QDir::isAbsolutePath(urlStr)) {
                    m_loginIconUrl = QUrl::fromLocalFile(urlStr);
                    changed = true;
                } else {
                    const QString appDir = QCoreApplication::applicationDirPath();
                    m_loginIconUrl = QUrl::fromLocalFile(QDir(appDir).filePath(urlStr));
                    changed = true;
                }
            }
        }
    }

    if (changed) {
        emit configChanged();
        Logger_InfoM("system", "BrandConfig", "Configuration loaded successfully");
    }

    return true;
}
