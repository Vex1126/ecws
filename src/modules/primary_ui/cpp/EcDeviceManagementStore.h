#pragma once

#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <atomic>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

class EcDeviceManagementStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString activeDeviceId READ activeDeviceId WRITE setActiveDeviceId NOTIFY activeDeviceIdChanged)
    Q_PROPERTY(bool databaseReady READ databaseReady NOTIFY databaseReadyChanged)

public:
    explicit EcDeviceManagementStore(QObject *parent = nullptr);

    static EcDeviceManagementStore *create(QQmlEngine *engine, QJSEngine *scriptEngine);

    QString activeDeviceId() const { return m_activeDeviceId; }
    void setActiveDeviceId(const QString &deviceId);

    bool databaseReady() const { return m_databaseReady; }

    Q_INVOKABLE bool ensureDatabase();
    Q_INVOKABLE bool deleteDevice(const QString &serialNumber);
    Q_INVOKABLE QVariantList loadDevicesFromDatabase();
    Q_INVOKABLE QVariantMap queryExperimentStatistics(const QString &deviceSerial);
    /// 添加设备弹窗：扫描局域网在线设备（mock；独占模式，忙时直接返回 busy）
    Q_INVOKABLE QVariantMap scanOnlineDevicesForAddDialog();

signals:
    void activeDeviceIdChanged();
    void databaseReadyChanged();

private:
    bool openDatabase();
    void loadActiveDeviceId();
    void persistActiveDeviceId();

    QString m_activeDeviceId;
    QString m_connectionName;
    bool m_databaseReady = false;
    std::atomic<bool> m_onlineDeviceScanBusy { false };
};

} // namespace Ms
