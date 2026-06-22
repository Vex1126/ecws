#include "EcHostSettingsKeyMap.h"

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES

#include "system_settings/ISystemSettingsService.h"

#include <QJsonValue>
#include <QVariantMap>

namespace ec_host::settings {

namespace {

enum class ValueKind { String, Bool01 };

struct SettingMapEntry {
    const char* legacyKey;
    const char* l1Category;
    const char* l1Field;
    ValueKind kind;
};

const SettingMapEntry kSettingMap[] = {
    {"login.idle_timeout_minutes", "login", "sessionTimeoutMinutes", ValueKind::String},
    {"login.default_password", "login", "initialPassword", ValueKind::String},
    {"login.force_change_on_first", "login", "forcePasswordChangeOnFirstLogin", ValueKind::Bool01},

    {"interface.font_size", "interface", "fontSize", ValueKind::String},

    {"log.log_level", "logging", "logLevel", ValueKind::String},
    {"log.log_path", "logging", "logPath", ValueKind::String},
    {"log.max_file_size", "logging", "maxLogSize", ValueKind::String},
    {"log.retention_days", "logging", "retentionDays", ValueKind::String},
    {"log.system_log", "logging", "enableSystemLog", ValueKind::Bool01},
    {"log.user_op_log", "logging", "enableOperationLog", ValueKind::Bool01},
    {"log.error_log", "logging", "enableErrorLog", ValueKind::Bool01},
    {"log.show_realtime", "logging", "showRealtimeLog", ValueKind::Bool01},

    {"data_storage.data_path", "storage", "dataPath", ValueKind::String},
    {"data_storage.backup_path", "storage", "backupPath", ValueKind::String},
    {"data_storage.naming_template", "storage", "namingTemplate", ValueKind::String},
    {"data_storage.file_extension", "storage", "fileExtension", ValueKind::String},
    {"data_storage.file_prefix", "storage", "filePrefix", ValueKind::String},
    {"data_storage.file_suffix", "storage", "fileSuffix", ValueKind::String},
    {"data_storage.date_format", "storage", "dateFormat", ValueKind::String},
    {"data_storage.time_format", "storage", "timeFormat", ValueKind::String},
    {"data_storage.delimiter", "storage", "separator", ValueKind::String},
    {"data_storage.auto_save_interval", "storage", "autoSaveInterval", ValueKind::String},

    {"instrument_comm.protocol_type", "communication", "protocol", ValueKind::String},
    {"instrument_comm.serial_port", "communication", "comPort", ValueKind::String},
    {"instrument_comm.baud_rate", "communication", "baudRate", ValueKind::String},
    {"instrument_comm.data_bits", "communication", "dataBits", ValueKind::String},
    {"instrument_comm.stop_bits", "communication", "stopBits", ValueKind::String},
    {"instrument_comm.parity", "communication", "parity", ValueKind::String},
    {"instrument_comm.serial_timeout", "communication", "serialTimeout", ValueKind::String},
    {"instrument_comm.ip_address", "communication", "ipAddress", ValueKind::String},
    {"instrument_comm.port_number", "communication", "port", ValueKind::String},
    {"instrument_comm.tcp_timeout", "communication", "timeout", ValueKind::String},
    {"instrument_comm.auto_reconnect", "communication", "autoReconnect", ValueKind::Bool01},

    {"interface.theme", "interface", "theme", ValueKind::String},
    {"interface.language", "interface", "language", ValueKind::String},

    {"units.mass_unit", "units", "massUnit", ValueKind::String},
    {"units.time_unit", "units", "timeUnit", ValueKind::String},
    {"units.concentration_unit", "units", "concentrationUnit", ValueKind::String},
    {"units.temperature_unit", "units", "temperatureUnit", ValueKind::String},
    {"units.pressure_unit", "units", "pressureUnit", ValueKind::String},
    {"units.ion_intensity_unit", "units", "intensityUnit", ValueKind::String},
    {"units.date_format", "units", "dateFormat", ValueKind::String},
    {"units.time_format", "units", "timeFormat", ValueKind::String},
    {"units.decimal_places", "units", "decimalPlaces", ValueKind::String},
    {"units.number_precision", "units", "numericalPrecision", ValueKind::String},

    {"advanced.auto_update", "advanced", "autoUpdate", ValueKind::Bool01},
    {"advanced.max_data_load", "advanced", "maxDataFiles", ValueKind::String},
    {"advanced.self_check_interval", "advanced", "instrumentCheckInterval", ValueKind::String},
    {"advanced.auto_cache_cleanup", "advanced", "cacheAutoClean", ValueKind::Bool01},

    {"cloud.cloud_enabled", "cloud", "enabled", ValueKind::Bool01},
    {"cloud.server_url", "cloud", "baseUrl", ValueKind::String},
    {"cloud.api_key", "cloud", "apiKey", ValueKind::String},
    {"cloud.sync_interval", "cloud", "syncIntervalMinutes", ValueKind::String},
};

const SettingMapEntry* findEntry(const QString& legacyKey)
{
    for (const SettingMapEntry& entry : kSettingMap) {
        if (legacyKey == QLatin1String(entry.legacyKey))
            return &entry;
    }
    return nullptr;
}

QVariant valueFromNestedMap(const QVariantMap& map, const QString& category, const QString& field)
{
    return map.value(category).toMap().value(field);
}

void insertIntoNestedMap(QVariantMap* map, const QString& category, const QString& field, const QVariant& value)
{
    QVariantMap group = map->value(category).toMap();
    group.insert(field, value);
    map->insert(category, group);
}

QString legacyModuleFromKey(const QString& legacyKey)
{
    const int dot = legacyKey.indexOf(QLatin1Char('.'));
    if (dot <= 0)
        return {};
    return legacyKey.left(dot);
}

} // namespace

bool isLegacyLocalSettingKey(const QString& legacyKey)
{
    if (legacyKey.startsWith(QStringLiteral("session.")))
        return true;
    if (legacyKey.startsWith(QStringLiteral("ec/")))
        return legacyKey != QStringLiteral("ec/active_device_serial");
    if (legacyKey.startsWith(QStringLiteral("ui.")))
        return true;
    if (legacyKey == QStringLiteral("interface.ui_locale")
        || legacyKey == QStringLiteral("interface.font_family"))
        return true;
    if (legacyKey == QStringLiteral("instrument_comm.protocol_probe_enabled"))
        return true;
    if (legacyKey == QStringLiteral("cloud.method_sync") || legacyKey == QStringLiteral("cloud.spectrum_sync"))
        return true;
    return false;
}

bool isLegacySettingMappedToL1(const QString& legacyKey)
{
    return findEntry(legacyKey) != nullptr;
}

bool legacyKeyToL1DottedPath(const QString& legacyKey, QString* l1PathOut)
{
    const SettingMapEntry* entry = findEntry(legacyKey);
    if (!entry || !l1PathOut)
        return false;
    *l1PathOut = QString::fromLatin1(entry->l1Category) + QLatin1Char('.') + QString::fromLatin1(entry->l1Field);
    return true;
}

QString legacyModuleToL1Category(const QString& legacyModule)
{
    if (legacyModule == QStringLiteral("log"))
        return QStringLiteral("logging");
    if (legacyModule == QStringLiteral("data_storage"))
        return QStringLiteral("storage");
    if (legacyModule == QStringLiteral("instrument_comm"))
        return QStringLiteral("communication");
    return legacyModule;
}

QString legacyStringFromL1Value(const QString& legacyKey, const QVariant& value)
{
    const SettingMapEntry* entry = findEntry(legacyKey);
    if (!entry)
        return value.toString();

    if (entry->kind == ValueKind::Bool01) {
        if (value.typeId() == QMetaType::Bool)
            return value.toBool() ? QStringLiteral("1") : QStringLiteral("0");
        return value.toString();
    }
    return value.toString();
}

QVariant l1ValueFromLegacyString(const QString& legacyKey, const QString& legacyValue)
{
    const SettingMapEntry* entry = findEntry(legacyKey);
    if (!entry)
        return legacyValue;

    if (entry->kind == ValueKind::Bool01)
        return legacyValue == QStringLiteral("1") || legacyValue.compare(QStringLiteral("true"), Qt::CaseInsensitive) == 0;
    return legacyValue;
}

QString readLegacySetting(bentchtop::modules::system_settings::ISystemSettingsService* service,
                          const QString& legacyKey)
{
    if (!service || !service->isReady())
        return {};

    const SettingMapEntry* entry = findEntry(legacyKey);
    if (!entry)
        return {};

    const QVariantMap applied = service->loadApplied();
    const QVariant value = valueFromNestedMap(applied, QString::fromLatin1(entry->l1Category),
                                              QString::fromLatin1(entry->l1Field));
    if (!value.isValid())
        return {};
    return legacyStringFromL1Value(legacyKey, value);
}

bool writeLegacySetting(bentchtop::modules::system_settings::ISystemSettingsService* service,
                        const QString& legacyKey,
                        const QString& legacyValue)
{
    if (!service || !service->isReady())
        return false;

    const SettingMapEntry* entry = findEntry(legacyKey);
    if (!entry)
        return false;

    QVariantMap edited = service->loadApplied();
    insertIntoNestedMap(&edited, QString::fromLatin1(entry->l1Category), QString::fromLatin1(entry->l1Field),
                        l1ValueFromLegacyString(legacyKey, legacyValue));
    return service->persistOverrides(edited);
}

bool removeLegacySetting(bentchtop::modules::system_settings::ISystemSettingsService* service,
                         const QString& legacyKey)
{
    if (!service || !service->isReady())
        return false;

    const SettingMapEntry* entry = findEntry(legacyKey);
    if (!entry)
        return false;

    const QVariantMap defaults = service->defaults();
    const QVariant defaultValue =
        valueFromNestedMap(defaults, QString::fromLatin1(entry->l1Category), QString::fromLatin1(entry->l1Field));

    QVariantMap edited = service->loadApplied();
    insertIntoNestedMap(&edited, QString::fromLatin1(entry->l1Category), QString::fromLatin1(entry->l1Field),
                        defaultValue);
    return service->persistOverrides(edited);
}

bool removeLegacySettingsByModule(bentchtop::modules::system_settings::ISystemSettingsService* service,
                                  const QString& legacyModule)
{
    if (!service || !service->isReady())
        return false;

    const QVariantMap defaults = service->defaults();
    QVariantMap edited = service->loadApplied();
    bool changed = false;

    for (const SettingMapEntry& entry : kSettingMap) {
        if (legacyModuleFromKey(QString::fromLatin1(entry.legacyKey)) != legacyModule)
            continue;
        const QVariant defaultValue =
            valueFromNestedMap(defaults, QString::fromLatin1(entry.l1Category), QString::fromLatin1(entry.l1Field));
        insertIntoNestedMap(&edited, QString::fromLatin1(entry.l1Category), QString::fromLatin1(entry.l1Field),
                            defaultValue);
        changed = true;
    }
    return !changed || service->persistOverrides(edited);
}

QJsonObject legacySettingsByModule(bentchtop::modules::system_settings::ISystemSettingsService* service,
                                   const QString& legacyModule)
{
    QJsonObject result;
    if (!service || !service->isReady())
        return result;

    for (const SettingMapEntry& entry : kSettingMap) {
        const QString legacyKey = QString::fromLatin1(entry.legacyKey);
        if (legacyModuleFromKey(legacyKey) != legacyModule)
            continue;
        const QString value = readLegacySetting(service, legacyKey);
        if (!value.isEmpty())
            result.insert(legacyKey, value);
    }
    return result;
}

namespace {

struct SecurityPolicyMapEntry {
    const char* policyKey;
    const char* l1Category;
    const char* l1Field;
    const char* defaultValue;
};

const SecurityPolicyMapEntry kSecurityPolicyMap[] = {
    {"password_min_length", "login", "passwordMinLength", "8"},
    {"login_fail_lock_count", "login", "maxLoginAttempts", "5"},
    {"login_lock_minutes", "login", "lockoutMinutes", "15"},
    {"password_expiry_days", "", "", "90"},
    {"password_history_limit", "", "", "3"},
    {"password_complexity", "login", "requireSpecialChar", "alpha_num"},
};

const SecurityPolicyMapEntry* findSecurityPolicyEntry(const QString& policyKey)
{
    for (const SecurityPolicyMapEntry& entry : kSecurityPolicyMap) {
        if (policyKey == QLatin1String(entry.policyKey))
            return &entry;
    }
    return nullptr;
}

QString policyValueFromL1Field(bentchtop::modules::system_settings::ISystemSettingsService* service,
                               const SecurityPolicyMapEntry& entry)
{
    if (!service || !service->isReady())
        return QString::fromLatin1(entry.defaultValue);

    if (entry.l1Category[0] == '\0')
        return QString::fromLatin1(entry.defaultValue);

    const QVariantMap applied = service->loadApplied();
    const QVariant value =
        valueFromNestedMap(applied, QString::fromLatin1(entry.l1Category), QString::fromLatin1(entry.l1Field));
    if (!value.isValid())
        return QString::fromLatin1(entry.defaultValue);

    if (qstrcmp(entry.policyKey, "password_complexity") == 0)
        return value.toBool() ? QStringLiteral("alpha_num") : QStringLiteral("alpha");
    return value.toString();
}

QJsonObject securityPolicyObject(const QString& policyKey, const QString& value, const QString& defaultValue, int index)
{
    QJsonObject row;
    row.insert(QStringLiteral("policy_id"), index + 1);
    row.insert(QStringLiteral("policy_key"), policyKey);
    row.insert(QStringLiteral("policy_value"), value);
    row.insert(QStringLiteral("default_value"), defaultValue);
    row.insert(QStringLiteral("is_deleted"), 0);
    return row;
}

} // namespace

QJsonArray legacySecurityPolicies(bentchtop::modules::system_settings::ISystemSettingsService* service)
{
    QJsonArray arr;
    int index = 0;
    for (const SecurityPolicyMapEntry& entry : kSecurityPolicyMap) {
        const QString key = QString::fromLatin1(entry.policyKey);
        const QString defaultValue = QString::fromLatin1(entry.defaultValue);
        arr.append(securityPolicyObject(key, policyValueFromL1Field(service, entry), defaultValue, index++));
    }
    return arr;
}

QJsonObject legacySecurityPolicyByKey(bentchtop::modules::system_settings::ISystemSettingsService* service,
                                      const QString& policyKey)
{
    const SecurityPolicyMapEntry* entry = findSecurityPolicyEntry(policyKey);
    if (!entry)
        return {};

    int index = 0;
    for (const SecurityPolicyMapEntry& candidate : kSecurityPolicyMap) {
        if (&candidate == entry)
            break;
        ++index;
    }

    const QString defaultValue = QString::fromLatin1(entry->defaultValue);
    return securityPolicyObject(policyKey, policyValueFromL1Field(service, *entry), defaultValue, index);
}

bool writeLegacySecurityPolicy(bentchtop::modules::system_settings::ISystemSettingsService* service,
                               const QString& policyKey,
                               const QString& policyValue)
{
    const SecurityPolicyMapEntry* entry = findSecurityPolicyEntry(policyKey);
    if (!service || !service->isReady() || !entry || entry->l1Category[0] == '\0')
        return false;

    QVariant l1Value;
    if (qstrcmp(entry->policyKey, "password_complexity") == 0)
        l1Value = policyValue == QStringLiteral("alpha_num");
    else
        l1Value = policyValue;

    QVariantMap edited = service->loadApplied();
    insertIntoNestedMap(&edited, QString::fromLatin1(entry->l1Category), QString::fromLatin1(entry->l1Field), l1Value);
    return service->persistOverrides(edited);
}

bool resetLegacySecurityPolicy(bentchtop::modules::system_settings::ISystemSettingsService* service,
                               const QString& policyKey)
{
    const SecurityPolicyMapEntry* entry = findSecurityPolicyEntry(policyKey);
    if (!entry)
        return false;
    if (entry->l1Category[0] == '\0')
        return true;
    return writeLegacySecurityPolicy(service, policyKey, QString::fromLatin1(entry->defaultValue));
}

} // namespace ec_host::settings

#endif
