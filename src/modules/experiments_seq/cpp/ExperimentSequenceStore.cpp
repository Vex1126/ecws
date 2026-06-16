#include "ExperimentSequenceStore.h"
#include "ExperimentSequenceDatabase.h"
#include "ExperimentSequenceStorePrivate.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtQml/QQmlEngine>

namespace Ms {

Q_LOGGING_CATEGORY(esStoreLog, "ms.experiments_seq.store")

ExperimentSequenceStore *ExperimentSequenceStore::s_instance = nullptr;

ExperimentSequenceStore::ExperimentSequenceStore(QObject *parent)
    : QObject(parent)
{
    m_runningStepTimer.setInterval(3000);
    connect(&m_runningStepTimer, &QTimer::timeout, this, &ExperimentSequenceStore::advanceRunningSteps);

    loadFromDatabase();
    if (sequencesEmpty())
        initDefaultData();
    else
        notifyChannelAndSelection();
}

ExperimentSequenceStore::~ExperimentSequenceStore() = default;

bool ExperimentSequenceStore::databaseReady() const
{
    return m_databaseReady && m_database && m_database->isOpen();
}

bool ExperimentSequenceStore::ensureDatabase()
{
    if (m_databaseReady)
        return m_database && m_database->isOpen();

    m_databaseReady = true;
    if (!m_database)
        m_database = std::make_unique<ExperimentSequenceDatabase>();

    const QString bundlePath = QDir(QCoreApplication::applicationDirPath())
                                   .filePath(QStringLiteral("db/experiments_seq.db"));
    if (!m_database->openUserDatabase(bundlePath)) {
        qCWarning(esStoreLog) << "Experiment sequence database unavailable:" << m_database->lastError();
        emit databaseReadyChanged();
        return false;
    }
    emit databaseReadyChanged();
    return true;
}

void ExperimentSequenceStore::loadFromDatabase()
{
    if (!ensureDatabase())
        return;

    int active = 0;
    int total = 16;
    int available = 3;
    QHash<int, QString> selected;
    if (m_database->loadWorkspace(&active, &selected, &total, &available,
                                  &m_deviceSerial, &m_deviceName)) {
        m_activeChannel = active;
        m_totalChannels = qMax(1, total);
        m_availableChannels = qMax(1, qMin(available, m_totalChannels));
        m_selectedSequenceIds = selected;
    }

    m_channelSequences = m_database->loadChannelSequences();
    for (int ch = 0; ch < m_availableChannels; ++ch) {
        if (!m_channelSequences.contains(ch))
            m_channelSequences.insert(ch, {});
    }
}

bool ExperimentSequenceStore::sequencesEmpty() const
{
    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        if (!it.value().isEmpty())
            return false;
    }
    return true;
}

void ExperimentSequenceStore::applyDeviceContext(const QVariantMap &deviceInfo)
{
    const bool visible = deviceInfo.value(QStringLiteral("visible")).toBool();

    int total = m_totalChannels;
    int available = m_availableChannels;
    QString serial = m_deviceSerial;
    QString name = m_deviceName;

    if (visible) {
        int channelCount = deviceInfo.value(QStringLiteral("channel_count")).toInt();
        if (channelCount <= 0)
            channelCount = deviceInfo.value(QStringLiteral("channels")).toInt();
        if (channelCount > 0) {
            total = channelCount;
            available = channelCount;
        }

        serial = deviceInfo.value(QStringLiteral("device_serial")).toString();
        if (serial.isEmpty())
            serial = deviceInfo.value(QStringLiteral("serial")).toString();
        name = deviceInfo.value(QStringLiteral("device_name")).toString();
        if (name.isEmpty())
            name = deviceInfo.value(QStringLiteral("name")).toString();
    }

    const bool changed = total != m_totalChannels
                         || available != m_availableChannels
                         || serial != m_deviceSerial
                         || name != m_deviceName;

    m_totalChannels = qMax(1, total);
    m_availableChannels = qMax(1, qMin(available, m_totalChannels));
    m_deviceSerial = serial;
    m_deviceName = name;

    if (m_activeChannel >= m_availableChannels)
        setActiveChannel(qMax(0, m_availableChannels - 1));

    for (int ch = 0; ch < m_availableChannels; ++ch) {
        if (!m_channelSequences.contains(ch))
            m_channelSequences.insert(ch, {});
    }

    if (changed) {
        if (ensureDatabase())
            persist();
        emit deviceContextChanged();
    }
}

ExperimentSequenceStore *ExperimentSequenceStore::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    auto *store = new ExperimentSequenceStore();
    s_instance = store;
    engine->setObjectOwnership(store, QQmlEngine::CppOwnership);
    return store;
}

ExperimentSequenceStore *ExperimentSequenceStore::instance()
{
    return s_instance;
}

QVariantList ExperimentSequenceStore::currentChannelSequences() const
{
    return m_channelSequences.value(m_activeChannel);
}

QVariantMap ExperimentSequenceStore::selectedSequence() const
{
    const auto id = selectedSequenceId();
    if (id.isEmpty())
        return {};

    for (const auto &entry : currentChannelSequences()) {
        const auto seq = entry.toMap();
        if (seq.value(QStringLiteral("id")).toString() == id)
            return seq;
    }
    return {};
}

bool ExperimentSequenceStore::channelHasSequences(int channel) const
{
    return !m_channelSequences.value(channel).isEmpty();
}

bool ExperimentSequenceStore::canExecute() const
{
    const auto seq = selectedSequence();
    return !seq.isEmpty()
           && seq.value(QStringLiteral("isLocked")).toBool()
           && !hasRunningInChannel();
}

bool ExperimentSequenceStore::canLock() const
{
    const auto seq = selectedSequence();
    return !seq.isEmpty()
           && !seq.value(QStringLiteral("isLocked")).toBool()
           && !seq.value(QStringLiteral("isRunning")).toBool();
}

bool ExperimentSequenceStore::canUnlock() const
{
    const auto seq = selectedSequence();
    return !seq.isEmpty()
           && seq.value(QStringLiteral("isLocked")).toBool()
           && !seq.value(QStringLiteral("isRunning")).toBool();
}

void ExperimentSequenceStore::setActiveChannel(int channel)
{
    if (channel < 0 || channel >= totalChannels() || channel >= availableChannels())
        return;
    if (m_activeChannel == channel)
        return;
    m_activeChannel = channel;
    persist();
    emit activeChannelChanged();
    emit channelDataChanged();
    emit selectionChanged();
}

void ExperimentSequenceStore::selectSequence(const QString &sequenceId)
{
    m_selectedSequenceIds.insert(m_activeChannel, sequenceId);
    persist();
    emit selectionChanged();
}

void ExperimentSequenceStore::notifyChannelAndSelection()
{
    emit channelDataChanged();
    emit selectionChanged();
}

void ExperimentSequenceStore::persist()
{
    if (!ensureDatabase())
        return;

    if (!m_database->saveWorkspace(m_activeChannel,
                                   m_selectedSequenceIds,
                                   m_totalChannels,
                                   m_availableChannels,
                                   m_deviceSerial,
                                   m_deviceName)) {
        qCWarning(esStoreLog) << "Failed to save workspace:" << m_database->lastError();
    }

    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        for (const auto &entry : it.value()) {
            auto seq = entry.toMap();
            seq.insert(QStringLiteral("channelId"), it.key());
            if (!m_deviceSerial.isEmpty())
                seq.insert(QStringLiteral("deviceSerial"), m_deviceSerial);
            if (!m_database->upsertSequence(seq))
                qCWarning(esStoreLog) << "Failed to save sequence:" << m_database->lastError();
        }
    }
}

} // namespace Ms
