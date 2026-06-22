#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
#include "bentchtop/EcHostSettingsKeyMap.h"
#endif
#include "db/SettingsSchema.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QString>
#include <QDebug>

bool initSettingsSchema(const QSqlDatabase& db)
{
    if (!db.isValid() || !db.isOpen()) return false;

    QSqlQuery q(db);

    // setting_default: 系统默认配置，只读，不可修改
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS setting_default ("
            "key TEXT PRIMARY KEY, "
            "value TEXT NOT NULL, "
            "module TEXT)")) {
        qCritical() << "Failed to create setting_default:" << q.lastError().text();
        return false;
    }
    // setting_usr: 用户配置，可读写
    if (!q.exec(
            "CREATE TABLE IF NOT EXISTS setting_usr ("
            "key TEXT PRIMARY KEY, "
            "value TEXT NOT NULL, "
            "module TEXT, "
            "gmt_modified DATETIME DEFAULT CURRENT_TIMESTAMP)")) {
        qCritical() << "Failed to create setting_usr:" << q.lastError().text();
        return false;
    }
    q.exec("CREATE INDEX IF NOT EXISTS idx_setting_usr_module ON setting_usr (module)");

    // 初始化 setting_default 默认值
    QSqlQuery def(db);
    def.prepare("INSERT OR IGNORE INTO setting_default (key, value, module) VALUES (:k, :v, :m)");
    struct SettingSeed { const char* k; const char* v; const char* m; } settingSeeds[] = {
        {"instrument_comm.protocol_type", "串口", "instrument_comm"},
        {"instrument_comm.serial_port", "COM1", "instrument_comm"},
        {"instrument_comm.baud_rate", "9600", "instrument_comm"},
        {"instrument_comm.data_bits", "8", "instrument_comm"},
        {"instrument_comm.stop_bits", "1", "instrument_comm"},
        {"instrument_comm.parity", "None", "instrument_comm"},
        {"instrument_comm.serial_timeout", "5000", "instrument_comm"},
        {"instrument_comm.ip_address", "192.168.1.100", "instrument_comm"},
        {"instrument_comm.port_number", "8080", "instrument_comm"},
        {"instrument_comm.tcp_timeout", "5000", "instrument_comm"},
        {"instrument_comm.auto_reconnect", "1", "instrument_comm"},
        {"instrument_comm.protocol_probe_enabled", "1", "instrument_comm"},
        {"data_storage.data_path", "D:\\MSData\\RawData", "data_storage"},
        {"data_storage.backup_path", "D:\\MSData\\Backup", "data_storage"},
        {"data_storage.naming_template", "自定义", "data_storage"},
        {"data_storage.file_extension", ".raw", "data_storage"},
        {"data_storage.file_prefix", "", "data_storage"},
        {"data_storage.file_suffix", "", "data_storage"},
        {"data_storage.date_format", "YYYYMMDD", "data_storage"},
        {"data_storage.time_format", "HHmmss", "data_storage"},
        {"data_storage.delimiter", "", "data_storage"},
        {"data_storage.auto_save_interval", "", "data_storage"},
        {"log.log_level", "INFO", "log"},
        {"log.log_path", "D:\\MSData\\Logs", "log"},
        {"log.max_file_size", "100", "log"},
        {"log.retention_days", "30", "log"},
        {"log.system_log", "1", "log"},
        {"log.user_op_log", "1", "log"},
        {"log.error_log", "1", "log"},
        {"log.show_realtime", "0", "log"},
        {"interface.theme", "浅色", "interface"},
        {"interface.language", "简体中文", "interface"},
        {"interface.font_family", "Microsoft YaHei", "interface"},
        {"interface.font_size", "14", "interface"},
        {"units.mass_unit", "Da", "units"},
        {"units.time_unit", "min", "units"},
        {"units.concentration_unit", "ng/mL", "units"},
        {"units.temperature_unit", "°C", "units"},
        {"units.pressure_unit", "mbar", "units"},
        {"units.ion_intensity_unit", "cps", "units"},
        {"units.date_format", "YYYY-MM-DD", "units"},
        {"units.time_format", "HH:mm:ss", "units"},
        {"units.decimal_places", "4", "units"},
        {"units.number_precision", "auto", "units"},
        {"advanced.auto_update", "1", "advanced"},
        {"advanced.max_data_load", "10", "advanced"},
        {"advanced.self_check_interval", "24", "advanced"},
        {"advanced.auto_cache_cleanup", "1", "advanced"},
        {"cloud.cloud_enabled", "0", "cloud"},
        {"cloud.server_url", "https://cloud.example.com", "cloud"},
        {"cloud.api_key", "", "cloud"},
        {"cloud.method_sync", "1", "cloud"},
        {"cloud.spectrum_sync", "1", "cloud"},
        {"cloud.sync_interval", "24", "cloud"},
        {"login.idle_timeout_minutes", "10", "login"},
        {"login.default_password", "CHANGEME", "login"}
    };
    for (const SettingSeed &s : settingSeeds) {
        const QString key = QString::fromUtf8(s.k);
#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
        if (ec_host::settings::isLegacySettingMappedToL1(key))
            continue;
#endif
        def.bindValue(":k", key);
        def.bindValue(":v", QString::fromUtf8(s.v));
        def.bindValue(":m", QString::fromUtf8(s.m));
        def.exec();
    }

    return true;
}
