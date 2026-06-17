#pragma once

#include <QtCore/QHash>
#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QTimer>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

#include <memory>

namespace Ms {

class ExperimentSequenceDatabase;

class ExperimentSequenceStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(int activeChannel READ activeChannel WRITE setActiveChannel NOTIFY activeChannelChanged)
    Q_PROPERTY(QString selectedSequenceId READ selectedSequenceId NOTIFY selectionChanged)
    Q_PROPERTY(int availableChannels READ availableChannels NOTIFY deviceContextChanged)
    Q_PROPERTY(int totalChannels READ totalChannels NOTIFY deviceContextChanged)
    Q_PROPERTY(QString activeDeviceSerial READ activeDeviceSerial NOTIFY deviceContextChanged)
    Q_PROPERTY(QString activeDeviceName READ activeDeviceName NOTIFY deviceContextChanged)
    Q_PROPERTY(bool databaseReady READ databaseReady NOTIFY databaseReadyChanged)
    Q_PROPERTY(int maxSequencesPerChannel READ maxSequencesPerChannel CONSTANT)
    Q_PROPERTY(QVariantList currentChannelSequences READ currentChannelSequences NOTIFY channelDataChanged)
    Q_PROPERTY(QVariantList sequencesForCopy READ allSequencesForCopy NOTIFY channelDataChanged)
    Q_PROPERTY(QVariantMap selectedSequence READ selectedSequence NOTIFY selectionChanged)
    Q_PROPERTY(bool canExecute READ canExecute NOTIFY selectionChanged)
    Q_PROPERTY(bool canLock READ canLock NOTIFY selectionChanged)
    Q_PROPERTY(bool canUnlock READ canUnlock NOTIFY selectionChanged)
    Q_PROPERTY(bool hasRunningInChannel READ hasRunningInChannel NOTIFY channelDataChanged)
    Q_PROPERTY(QVariantList runningSequences READ runningSequences NOTIFY runningSequencesChanged)

public:
    explicit ExperimentSequenceStore(QObject *parent = nullptr);
    ~ExperimentSequenceStore() override;

    static ExperimentSequenceStore *create(QQmlEngine *engine, QJSEngine *jsEngine);
    static ExperimentSequenceStore *instance();

    int activeChannel() const { return m_activeChannel; }
    void setActiveChannel(int channel);

    QString selectedSequenceId() const { return m_selectedSequenceIds.value(m_activeChannel); }
    int availableChannels() const { return m_availableChannels; }
    int totalChannels() const { return m_totalChannels; }
    QString activeDeviceSerial() const { return m_deviceSerial; }
    QString activeDeviceName() const { return m_deviceName; }
    bool databaseReady() const;
    int maxSequencesPerChannel() const { return 10; }

    QVariantList currentChannelSequences() const;
    QVariantMap selectedSequence() const;
    bool canExecute() const;
    bool canLock() const;
    bool canUnlock() const;
    bool hasRunningInChannel() const;
    QVariantList runningSequences() const;

    Q_INVOKABLE void applyDeviceContext(const QVariantMap &deviceInfo);
    Q_INVOKABLE QVariantList sequenceModules() const;
    Q_INVOKABLE bool channelHasSequences(int channel) const;
    Q_INVOKABLE bool channelHasRunning(int channel) const;
    Q_INVOKABLE bool createSequence(const QString &name, const QString &copySourceId = QString());
    Q_INVOKABLE QVariantList allSequencesForCopy() const;
    Q_INVOKABLE void selectSequence(const QString &sequenceId);
    Q_INVOKABLE void toggleLock();
    Q_INVOKABLE void execute();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void pauseChannel(int channel);
    Q_INVOKABLE void resumeChannel(int channel);
    Q_INVOKABLE void stopChannel(int channel);
    Q_INVOKABLE QVariantList channelSequences(int channel) const;
    Q_INVOKABLE QVariantMap monitorChannelState(int channel) const;
    Q_INVOKABLE QVariantList allMonitorChannels() const;
    Q_INVOKABLE int runningStepIndex(int channel) const;
    Q_INVOKABLE void moveStep(const QString &stepId, const QString &direction);
    Q_INVOKABLE void deleteStep(const QString &stepId);
    Q_INVOKABLE void addStep(const QString &type,
                             const QString &itemId,
                             const QString &name,
                             const QVariantMap &stepConfig = QVariantMap());
    Q_INVOKABLE void updateStepConfig(const QString &stepId, const QVariantMap &config);
    Q_INVOKABLE void renameSequence(const QString &name);
    Q_INVOKABLE void updateParameters(const QVariantMap &parameters);
    Q_INVOKABLE QVariantMap defaultParameters() const;
    Q_INVOKABLE QString importSequenceFromFile(const QString &path);
    Q_INVOKABLE QString exportSelectedSequenceToFile(const QString &filePath);
    Q_INVOKABLE QString printSelectedSequence();

signals:
    void activeChannelChanged();
    void channelDataChanged();
    void selectionChanged();
    void deviceContextChanged();
    void databaseReadyChanged();
    void sequenceRunningChanged(int channelId, const QVariantMap &runningInfo);
    void runningSequencesChanged();
    void monitorDataChanged();

private slots:
    void advanceRunningSteps();

private:
    bool ensureDatabase();
    void loadFromDatabase();
    QVariantMap makeDefaultParameters() const;
    QVariantMap makeSequence(const QString &id,
                             const QString &name,
                             int channelId,
                             const QVariantList &steps,
                             bool isLocked,
                             bool isRunning,
                             const QString &createdAt,
                             const QVariantMap &parameters) const;
    QVariantMap makeStep(const QString &id,
                         int ns,
                         const QString &type,
                         const QString &name,
                         const QString &methodId = QString(),
                         const QVariantMap &config = QVariantMap()) const;
    void initDefaultData();
    void renumberSteps(QVariantList &steps) const;
    void persist();
    void notifyChannelAndSelection();
    bool sequencesEmpty() const;
    QVariantMap findSequenceById(const QString &id) const;
    QVariantList cloneSteps(const QVariantList &sourceSteps) const;
    QVariantMap runningInfoForChannel(int channel) const;
    void emitRunningInfoForChannel(int channel);
    void refreshRunningStepTimer();

    mutable std::unique_ptr<ExperimentSequenceDatabase> m_database;
    QTimer m_runningStepTimer;
    QHash<int, int> m_runningStepByChannel;
    mutable bool m_databaseReady = false;

    QHash<int, QVariantList> m_channelSequences;
    QHash<int, QString> m_selectedSequenceIds;
    int m_activeChannel = 0;
    int m_availableChannels = 3;
    int m_totalChannels = 16;
    QString m_deviceSerial;
    QString m_deviceName;

    static ExperimentSequenceStore *s_instance;
};

} // namespace Ms
