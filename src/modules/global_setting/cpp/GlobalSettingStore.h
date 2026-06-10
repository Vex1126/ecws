#pragma once

#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

class GlobalSettingStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString lineFrequency READ lineFrequency NOTIFY settingsChanged)
    Q_PROPERTY(QString voltageAxis READ voltageAxis NOTIFY settingsChanged)
    Q_PROPERTY(QString currentAxis READ currentAxis NOTIFY settingsChanged)
    Q_PROPERTY(QString currentPolarity READ currentPolarity NOTIFY settingsChanged)
    Q_PROPERTY(int dataLength READ dataLength NOTIFY settingsChanged)
    Q_PROPERTY(bool timeSyncEnabled READ timeSyncEnabled NOTIFY settingsChanged)

public:
    explicit GlobalSettingStore(QObject *parent = nullptr);

    static GlobalSettingStore *create(QQmlEngine *engine, QJSEngine *jsEngine);

    QString lineFrequency() const { return m_lineFrequency; }
    QString voltageAxis() const { return m_voltageAxis; }
    QString currentAxis() const { return m_currentAxis; }
    QString currentPolarity() const { return m_currentPolarity; }
    int dataLength() const { return m_dataLength; }
    bool timeSyncEnabled() const { return m_timeSyncEnabled; }

    Q_INVOKABLE QVariantMap snapshot() const;
    Q_INVOKABLE bool matchesDraft(const QString &lineFrequency,
                                  const QVariantMap &axisDirection,
                                  const QString &currentPolarity,
                                  int dataLength,
                                  const QVariantMap &timeSync) const;
    Q_INVOKABLE bool save(const QString &lineFrequency,
                          const QVariantMap &axisDirection,
                          const QString &currentPolarity,
                          int dataLength,
                          const QVariantMap &timeSync);
    Q_INVOKABLE bool resetToDefaults();
    Q_INVOKABLE QString syncTimeToDeviceNow();

signals:
    void settingsChanged();

private:
    void applyValues(const QString &lineFrequency,
                     const QString &voltageAxis,
                     const QString &currentAxis,
                     const QString &currentPolarity,
                     int dataLength,
                     bool timeSyncEnabled,
                     bool persist);
    void loadPersistedData();
    void persist();

    static QString defaultLineFrequency();
    static QString defaultVoltageAxis();
    static QString defaultCurrentAxis();
    static QString defaultCurrentPolarity();
    static int defaultDataLength();
    static bool defaultTimeSyncEnabled();
    static bool isValidDataLength(int value);

    QString m_lineFrequency;
    QString m_voltageAxis;
    QString m_currentAxis;
    QString m_currentPolarity;
    int m_dataLength = 256;
    bool m_timeSyncEnabled = true;
};

} // namespace Ms
