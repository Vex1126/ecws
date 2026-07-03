#ifndef QT_BASE_DATABASE_MANAGER_H
#define QT_BASE_DATABASE_MANAGER_H

#include "qtbase_export.h"
#include <QObject>
#include <QSqlDatabase>
#include <QVariantMap>
#include <QVariantList>
#include <QJsonObject>
#include <QJsonArray>
#include <memory>
#include <atomic>

class IDatabaseBackend;

namespace bentchtop::modules::system_settings {
class ISystemSettingsService;
}

namespace bentchtop::modules::instrument_control {
class IInstrumentControlService;
}

class QT_BASE_EXPORT DatabaseManager : public QObject
{
    Q_OBJECT
public:
    explicit DatabaseManager(QObject* parent = nullptr);
    ~DatabaseManager();

    /// SQLite 文件（沿用原有 QML/C++ 调用方式）
    Q_INVOKABLE bool openDatabase(const QString& filePath);
    /// 通用入口：kind 见 DatabaseKind（0=SQLite 已实现；1/2 预留，需在工厂注册后端后可用）；options 见 DatabaseConnectionConfig::fromVariantMap
    Q_INVOKABLE bool connectDatabase(int kind, const QVariantMap& options = QVariantMap());
    Q_INVOKABLE void closeDatabase();
    /// 当前仅支持 SQLite 驱动下的自动建表；其它引擎需自行迁移
    Q_INVOKABLE bool initSchema();

    void setSystemSettingsService(bentchtop::modules::system_settings::ISystemSettingsService* service);
    void setInstrumentControlService(bentchtop::modules::instrument_control::IInstrumentControlService* service);

    // setting_* (default=只读, usr=可写; 查询优先usr,无则default)
    Q_INVOKABLE QString getSetting(const QString& key) const;
    Q_INVOKABLE bool setSetting(const QString& key, const QString& value);
    Q_INVOKABLE bool removeSetting(const QString& key);
    Q_INVOKABLE bool removeSettingsByModule(const QString& module);
    Q_INVOKABLE QJsonObject getSettingsByModule(const QString& module) const;

    /// EC 首页设备概览（来源：ec_device_info/ec_device_channel，按最近更新时间倒序）
    Q_INVOKABLE QJsonArray queryEcHomeDevices(int limit = 8) const;
    /// EC 全局设置页：当前激活且在线的设备（ec/active_device_serial → 否则取最近在线设备）
    Q_INVOKABLE QVariantMap queryEcActiveDevice() const;
    /// EC 设备管理页：设备列表（来源 ec_device_info / ec_device_channel）
    Q_INVOKABLE QVariantList queryEcManagementDevices() const;
    Q_INVOKABLE bool deleteEcDevice(const QString &deviceSerial);
    Q_INVOKABLE bool setEcActiveDeviceSerial(const QString &deviceSerial);
    /// 添加设备弹窗：扫描局域网在线设备（mock；独占模式，忙时直接返回 busy）
    Q_INVOKABLE QVariantMap scanEcOnlineDevicesForAddDialog();

    /// 优先级：DB `log.log_path` 非空 → LoggerDll 当前目录 → \<appDir\>/logs
    Q_PROPERTY(QString resolvedLogDirectoryPath READ resolvedLogDirectoryPath NOTIFY resolvedLogDirectoryPathChanged)
    QString resolvedLogDirectoryPath() const;
    /// 从数据库读取 `log.log_path` 并应用到 LoggerDll；可选写回 config/logger.conf
    Q_INVOKABLE bool applyLogDirectoryFromDatabase(bool persistToConfigFile);

signals:
    void errorOccurred(const QString& error);
    void resolvedLogDirectoryPathChanged();

private:
    QSqlDatabase sqlDatabase() const;
    bool isDatabaseOpen() const;

    bool useL1Settings() const;
    bool useL1Device() const;

#ifdef MS_EC_USE_BENTCHTOP_PACKAGES
    void emitStrictL1Unavailable(const QString& serviceName) const;
#endif

    bentchtop::modules::system_settings::ISystemSettingsService* m_systemSettings = nullptr;
    bentchtop::modules::instrument_control::IInstrumentControlService* m_instrumentControl = nullptr;

    std::unique_ptr<IDatabaseBackend> m_backend;
    std::atomic<bool> m_ecOnlineDeviceScanBusy { false };
};

#endif // QT_BASE_DATABASE_MANAGER_H
