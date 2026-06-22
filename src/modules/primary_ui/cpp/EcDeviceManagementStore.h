#pragma once

#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

class DatabaseManager;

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

    void bindDatabaseManager(DatabaseManager *databaseManager);

    Q_INVOKABLE bool ensureDatabase();
    Q_INVOKABLE bool deleteDevice(const QString &serialNumber);
    Q_INVOKABLE QVariantList loadDevicesFromDatabase();
    Q_INVOKABLE QVariantMap scanOnlineDevicesForAddDialog();

signals:
    void activeDeviceIdChanged();
    void databaseReadyChanged();

private:
    void refreshActiveDeviceIdFromBackend();
    void updateDatabaseReady();

    DatabaseManager *m_databaseManager = nullptr;
    QString m_activeDeviceId;
    bool m_databaseReady = false;
};

} // namespace Ms
