#ifndef EC_HOST_SETTINGS_KEY_MAP_H
#define EC_HOST_SETTINGS_KEY_MAP_H

#include <QJsonObject>
#include <QJsonArray>
#include <QString>
#include <QVariant>

namespace bentchtop::modules::system_settings {
class ISystemSettingsService;
}

namespace ec_host::settings {

bool isLegacyLocalSettingKey(const QString& legacyKey);

bool isLegacySettingMappedToL1(const QString& legacyKey);

/// Legacy flat key (e.g. login.idle_timeout_minutes) -> L1 dotted path (login.sessionTimeoutMinutes).
bool legacyKeyToL1DottedPath(const QString& legacyKey, QString* l1PathOut);

/// Legacy module name (login, log, data_storage) -> L1 top-level category key.
QString legacyModuleToL1Category(const QString& legacyModule);

QString legacyStringFromL1Value(const QString& legacyKey, const QVariant& value);
QVariant l1ValueFromLegacyString(const QString& legacyKey, const QString& legacyValue);

QString readLegacySetting(bentchtop::modules::system_settings::ISystemSettingsService* service,
                          const QString& legacyKey);
bool writeLegacySetting(bentchtop::modules::system_settings::ISystemSettingsService* service,
                        const QString& legacyKey,
                        const QString& legacyValue);
bool removeLegacySetting(bentchtop::modules::system_settings::ISystemSettingsService* service,
                         const QString& legacyKey);
bool removeLegacySettingsByModule(bentchtop::modules::system_settings::ISystemSettingsService* service,
                                  const QString& legacyModule);
QJsonObject legacySettingsByModule(bentchtop::modules::system_settings::ISystemSettingsService* service,
                                   const QString& legacyModule);

QJsonArray legacySecurityPolicies(bentchtop::modules::system_settings::ISystemSettingsService* service);
QJsonObject legacySecurityPolicyByKey(bentchtop::modules::system_settings::ISystemSettingsService* service,
                                      const QString& policyKey);
bool writeLegacySecurityPolicy(bentchtop::modules::system_settings::ISystemSettingsService* service,
                               const QString& policyKey,
                               const QString& policyValue);
bool resetLegacySecurityPolicy(bentchtop::modules::system_settings::ISystemSettingsService* service,
                               const QString& policyKey);

} // namespace ec_host::settings

#endif
