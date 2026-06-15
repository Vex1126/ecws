#pragma once

#include <QtCore/QHash>
#include <QtCore/QObject>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

class RealtimeMonitorStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(int activeChannel READ activeChannel WRITE setActiveChannel NOTIFY activeChannelChanged)
    Q_PROPERTY(QVariantList monitorChannels READ monitorChannels NOTIFY monitorDataChanged)
    Q_PROPERTY(QVariantMap activeChannelState READ activeChannelState NOTIFY monitorDataChanged)
    Q_PROPERTY(QVariantList channelLogs READ channelLogs NOTIFY channelLogsChanged)
    Q_PROPERTY(QVariantMap chartSettings READ chartSettings WRITE setChartSettings NOTIFY chartSettingsChanged)

public:
    explicit RealtimeMonitorStore(QObject *parent = nullptr);

    static RealtimeMonitorStore *create(QQmlEngine *engine, QJSEngine *jsEngine);

    int activeChannel() const { return m_activeChannel; }
    void setActiveChannel(int channel);

    QVariantList monitorChannels() const;
    QVariantMap activeChannelState() const;
    QVariantList channelLogs() const;
    QVariantMap chartSettings() const;
    void setChartSettings(const QVariantMap &settings);

    Q_INVOKABLE void setMonitorChannels(const QVariantList &channels);
    Q_INVOKABLE void addLog(int channelId, const QString &message);
    Q_INVOKABLE void clearLogs(int channelId);
    Q_INVOKABLE void patchChartSettings(const QVariantMap &patch);
    Q_INVOKABLE void seedDemoLogs();

signals:
    void activeChannelChanged();
    void monitorDataChanged();
    void channelLogsChanged();
    void chartSettingsChanged();

private:
    int m_activeChannel = 0;
    QVariantList m_monitorChannels;
    QHash<int, QVariantList> m_channelLogs;
    QVariantMap m_chartSettings;
};

} // namespace Ms
