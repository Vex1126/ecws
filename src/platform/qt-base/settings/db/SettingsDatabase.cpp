#include "db/DatabaseManager.h"
#include "bentchtop/EcHostSettingsKeyMap.h"
#include "LoggerDll.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "instrument_control/IInstrumentControlService.h"
#include "bentchtop/EcHostDeviceBridge.h"
#include "system_settings/ISystemSettingsService.h"
#endif
#include <QCoreApplication>
#include <QDir>
#include <QJsonObject>
#include <QJsonValue>
#include <QSqlError>
#include <QSqlQuery>
#include <QSqlRecord>

QString DatabaseManager::getSetting(const QString& key) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (key == QStringLiteral("ec/active_device_serial")) {
        if (!useL1Device()) {
            emitStrictL1Unavailable(QStringLiteral("Device"));
            return {};
        }
        return ec_host::device::activatedDeviceSerialFromL1(m_instrumentControl->deviceService());
    }
    if (ec_host::settings::isLegacyLocalSettingKey(key)) {
        // overlay 白名单：仅本地 SQLite
    } else {
        if (!useL1Settings()) {
            emitStrictL1Unavailable(QStringLiteral("SystemSettings"));
            return {};
        }
        if (ec_host::settings::isLegacySettingMappedToL1(key))
            return ec_host::settings::readLegacySetting(m_systemSettings, key);
        return {};
    }
#endif
    if (!isDatabaseOpen()) return QString();

    // 优先查 usr，无则查 default
    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT value FROM setting_usr WHERE key=:k");
    q.bindValue(":k", key);
    if (q.exec() && q.next()) {
        return q.value(0).toString();
    }
    q.prepare("SELECT value FROM setting_default WHERE key=:k");
    q.bindValue(":k", key);
    if (q.exec() && q.next()) {
        return q.value(0).toString();
    }
    return QString();
}

bool DatabaseManager::setSetting(const QString& key, const QString& value)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (key == QStringLiteral("ec/active_device_serial")) {
        if (!useL1Device()) {
            emitStrictL1Unavailable(QStringLiteral("Device"));
            return false;
        }
        return ec_host::device::setEcActiveDeviceViaL1(m_instrumentControl->deviceService(), value);
    }
    if (ec_host::settings::isLegacyLocalSettingKey(key)) {
        // overlay 白名单
    } else {
        if (!useL1Settings()) {
            emitStrictL1Unavailable(QStringLiteral("SystemSettings"));
            return false;
        }
        if (ec_host::settings::isLegacySettingMappedToL1(key)) {
            if (!ec_host::settings::writeLegacySetting(m_systemSettings, key, value)) {
                emit errorOccurred(QStringLiteral("L1 设置写入失败: %1").arg(key));
                return false;
            }
            if (key == QStringLiteral("log.log_path"))
                applyLogDirectoryFromDatabase(true);
            if (key.startsWith(QStringLiteral("instrument_comm.")) && useL1Device()) {
                m_systemSettings->applyCommunicationConfig(m_systemSettings->loadApplied(),
                                                           m_instrumentControl->deviceService());
            }
            return true;
        }
        emit errorOccurred(QStringLiteral("未知设置键: %1").arg(key));
        return false;
    }
#endif
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare(
        "INSERT INTO setting_usr (key, value, module, gmt_modified) "
        "VALUES (:k, :v, :m, CURRENT_TIMESTAMP) "
        "ON CONFLICT(key) DO UPDATE SET value=:v2, gmt_modified=CURRENT_TIMESTAMP");
    int dot = key.indexOf('.');
    QString module = dot > 0 ? key.left(dot) : QString();
    q.bindValue(":k", key);
    q.bindValue(":v", value);
    q.bindValue(":v2", value);
    q.bindValue(":m", module);
    if (!q.exec()) {
        Logger_ErrorM("system", "settings", "Failed to set setting: %s",
            qPrintable(key + QLatin1Char(' ') + q.lastError().text()));
        emit errorOccurred(q.lastError().text());
        return false;
    }
    if (key == QStringLiteral("log.log_path"))
        applyLogDirectoryFromDatabase(true);
    return true;
}

bool DatabaseManager::removeSetting(const QString& key)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (key == QStringLiteral("ec/active_device_serial")) {
        if (!useL1Device()) {
            emitStrictL1Unavailable(QStringLiteral("Device"));
            return false;
        }
        return ec_host::device::setEcActiveDeviceViaL1(m_instrumentControl->deviceService(), QString());
    }
    if (ec_host::settings::isLegacyLocalSettingKey(key)) {
        // overlay 白名单
    } else {
        if (!useL1Settings()) {
            emitStrictL1Unavailable(QStringLiteral("SystemSettings"));
            return false;
        }
        if (ec_host::settings::isLegacySettingMappedToL1(key))
            return ec_host::settings::removeLegacySetting(m_systemSettings, key);
        return false;
    }
#endif
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare("DELETE FROM setting_usr WHERE key=:k");
    q.bindValue(":k", key);
    if (!q.exec()) {
        Logger_ErrorM("system", "settings", "Failed to remove setting: %s",
            qPrintable(key + QLatin1Char(' ') + q.lastError().text()));
        return false;
    }
    return true;
}

bool DatabaseManager::removeSettingsByModule(const QString& module)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Settings()) {
        emitStrictL1Unavailable(QStringLiteral("SystemSettings"));
        return false;
    }
    if (!ec_host::settings::removeLegacySettingsByModule(m_systemSettings, module))
        return false;
    if (isDatabaseOpen()) {
        QSqlQuery q(sqlDatabase());
        q.prepare("DELETE FROM setting_usr WHERE module=:m");
        q.bindValue(":m", module);
        if (!q.exec()) {
            Logger_ErrorM("system", "settings", "Failed to remove local settings by module: %s",
                qPrintable(module + QLatin1Char(' ') + q.lastError().text()));
            return false;
        }
    }
    return true;
#else
    if (!isDatabaseOpen()) {
        emit errorOccurred("Database not open");
        return false;
    }
    QSqlQuery q(sqlDatabase());
    q.prepare("DELETE FROM setting_usr WHERE module=:m");
    q.bindValue(":m", module);
    if (!q.exec()) {
        Logger_ErrorM("system", "settings", "Failed to remove settings by module: %s",
            qPrintable(module + QLatin1Char(' ') + q.lastError().text()));
        return false;
    }
    return true;
#endif
}

QJsonObject DatabaseManager::getSettingsByModule(const QString& module) const
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Settings()) {
        emitStrictL1Unavailable(QStringLiteral("SystemSettings"));
        return {};
    }
    QJsonObject result = ec_host::settings::legacySettingsByModule(m_systemSettings, module);
    if (!isDatabaseOpen())
        return result;

    QSqlQuery q(sqlDatabase());
    q.prepare("SELECT key, value FROM setting_usr WHERE module=:m");
    q.bindValue(":m", module);
    if (q.exec()) {
        while (q.next()) {
            const QString key = q.value(0).toString();
            if (ec_host::settings::isLegacyLocalSettingKey(key)
                || !ec_host::settings::isLegacySettingMappedToL1(key))
                result.insert(key, q.value(1).toString());
        }
    }
    return result;
#else
    QJsonObject result;
    if (!isDatabaseOpen()) return result;

    QSqlQuery q(sqlDatabase());

    // 先取 default 作为基准
    if (module.isEmpty()) {
        q.prepare("SELECT key, value FROM setting_default");
    } else {
        q.prepare("SELECT key, value FROM setting_default WHERE module=:m");
        q.bindValue(":m", module);
    }
    if (q.exec()) {
        while (q.next()) {
            result.insert(q.value(0).toString(), q.value(1).toString());
        }
    }

    // 用 usr 覆盖
    if (module.isEmpty()) {
        q.prepare("SELECT key, value FROM setting_usr");
    } else {
        q.prepare("SELECT key, value FROM setting_usr WHERE module=:m");
        q.bindValue(":m", module);
    }
    if (q.exec()) {
        while (q.next()) {
            result.insert(q.value(0).toString(), q.value(1).toString());
        }
    }
    return result;
#endif
}

QString DatabaseManager::resolvedLogDirectoryPath() const
{
    const QString db = getSetting(QStringLiteral("log.log_path")).trimmed();
    if (!db.isEmpty())
        return QDir::fromNativeSeparators(db);
    char buf[4096];
    if (Logger_GetLogDirectory(buf, sizeof(buf)) == LOGGER_OK && buf[0] != '\0')
        return QString::fromUtf8(buf);
    if (QCoreApplication::instance())
        return QCoreApplication::applicationDirPath() + QStringLiteral("/logs");
    return QString();
}

bool DatabaseManager::applyLogDirectoryFromDatabase(bool persistToConfigFile)
{
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    if (!useL1Settings() && !isDatabaseOpen()) {
        emit resolvedLogDirectoryPathChanged();
        return false;
    }
#else
    if (!isDatabaseOpen() && !useL1Settings()) {
        emit resolvedLogDirectoryPathChanged();
        return false;
    }
#endif
    const QString path = getSetting(QStringLiteral("log.log_path")).trimmed();
    if (path.isEmpty()) {
        emit resolvedLogDirectoryPathChanged();
        return true;
    }
    const QByteArray utf8 = path.toUtf8();
    const int r = Logger_SetLogDirectory(utf8.constData());
    if (r != LOGGER_OK) {
        Logger_ErrorM("system", "settings", "Logger_SetLogDirectory failed: %d", r);
        emit resolvedLogDirectoryPathChanged();
        return false;
    }
    if (persistToConfigFile)
        Logger_PersistLogDirectoryToConfigFile();
    Logger_Flush();
    emit resolvedLogDirectoryPathChanged();
    return true;
}
