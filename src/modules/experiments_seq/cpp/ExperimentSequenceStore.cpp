#include "ExperimentSequenceStore.h"
#include "ExperimentSequenceDatabase.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDate>
#include <QtCore/QDateTime>
#include <algorithm>
#include <QtCore/QDir>
#include <QtCore/QLoggingCategory>
#include <QtQml/QQmlEngine>

namespace Ms {

namespace {

Q_LOGGING_CATEGORY(esStoreLog, "ms.experiments_seq.store")

} // namespace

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

QVariantMap ExperimentSequenceStore::makeDefaultParameters() const
{
    QVariantMap p;
    p.insert(QStringLiteral("electrodeSystem"), QStringLiteral("3-electrode"));
    p.insert(QStringLiteral("useInternalCircuit"), false);
    p.insert(QStringLiteral("dataSmoothing"), false);
    p.insert(QStringLiteral("smoothingPoints"), 5);
    p.insert(QStringLiteral("autoSave"), true);
    p.insert(QStringLiteral("saveInterval"), 300);
    p.insert(QStringLiteral("dataFormat"), QStringLiteral("bin"));
    p.insert(QStringLiteral("recordEnvParams"), false);
    p.insert(QStringLiteral("generateReport"), true);
    return p;
}

QVariantMap ExperimentSequenceStore::defaultParameters() const
{
    return makeDefaultParameters();
}

QVariantMap ExperimentSequenceStore::makeStep(const QString &id,
                                              int ns,
                                              const QString &type,
                                              const QString &name,
                                              const QString &methodId,
                                              const QVariantMap &config) const
{
    QVariantMap step;
    step.insert(QStringLiteral("id"), id);
    step.insert(QStringLiteral("ns"), ns);
    step.insert(QStringLiteral("type"), type);
    step.insert(QStringLiteral("name"), name);
    if (!methodId.isEmpty())
        step.insert(QStringLiteral("methodId"), methodId);
    if (!config.isEmpty())
        step.insert(QStringLiteral("config"), config);
    return step;
}

QVariantMap ExperimentSequenceStore::makeSequence(const QString &id,
                                                    const QString &name,
                                                    int channelId,
                                                    const QVariantList &steps,
                                                    bool isLocked,
                                                    bool isRunning,
                                                    const QString &createdAt,
                                                    const QVariantMap &parameters) const
{
    QVariantMap seq;
    seq.insert(QStringLiteral("id"), id);
    seq.insert(QStringLiteral("name"), name);
    seq.insert(QStringLiteral("channelId"), channelId);
    seq.insert(QStringLiteral("steps"), steps);
    seq.insert(QStringLiteral("isLocked"), isLocked);
    seq.insert(QStringLiteral("isRunning"), isRunning);
    seq.insert(QStringLiteral("isPaused"), false);
    seq.insert(QStringLiteral("isError"), false);
    seq.insert(QStringLiteral("errorMsg"), QString());
    seq.insert(QStringLiteral("createdAt"), createdAt);
    seq.insert(QStringLiteral("parameters"), parameters);
    return seq;
}

void ExperimentSequenceStore::initDefaultData()
{
    const auto params1 = makeDefaultParameters();
    auto params2 = makeDefaultParameters();
    params2.insert(QStringLiteral("electrodeSystem"), QStringLiteral("4-electrode"));
    params2.insert(QStringLiteral("dataSmoothing"), true);

    m_channelSequences.insert(0, QVariantList{
        makeSequence(QStringLiteral("seq-ch0-1"),
                     QStringLiteral("电化学综合测试"),
                     0,
                     QVariantList{
                         makeStep(QStringLiteral("s1"), 0, QStringLiteral("method"),
                                  QStringLiteral("开路电压 - 时间曲线 (OCPT)"), QStringLiteral("SYS-023")),
                         makeStep(QStringLiteral("s2"), 1, QStringLiteral("method"),
                                  QStringLiteral("计时电流法 (CA)"), QStringLiteral("SYS-006")),
                         makeStep(QStringLiteral("s3"), 2, QStringLiteral("loop"), QStringLiteral("Loop"), QString(),
                                  QVariantMap{{QStringLiteral("loopTo"), 1}, {QStringLiteral("nc"), 9}}),
                     },
                     false, false, QStringLiteral("2026-06-03"), params1),
        makeSequence(QStringLiteral("seq-ch0-2"),
                     QStringLiteral("CV-EIS组合测试"),
                     0,
                     QVariantList{
                         makeStep(QStringLiteral("s4"), 0, QStringLiteral("method"),
                                  QStringLiteral("循环伏安法 (CV)"), QStringLiteral("SYS-001")),
                         makeStep(QStringLiteral("s5"), 1, QStringLiteral("wait"), QStringLiteral("Wait"), QString(),
                                  QVariantMap{{QStringLiteral("waitTime"), 5},
                                              {QStringLiteral("waitCondition"), QStringLiteral("time")}}),
                         makeStep(QStringLiteral("s6"), 2, QStringLiteral("method"),
                                  QStringLiteral("交流阻抗测量 (IMP)"), QStringLiteral("SYS-027")),
                     },
                     true, false, QStringLiteral("2026-06-02"), params2),
    });
    m_channelSequences.insert(1, {});
    m_channelSequences.insert(2, {});
    m_selectedSequenceIds.insert(0, QStringLiteral("seq-ch0-1"));
    persist();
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

bool ExperimentSequenceStore::hasRunningInChannel() const
{
    return channelHasRunning(m_activeChannel);
}

bool ExperimentSequenceStore::channelHasRunning(int channel) const
{
    for (const auto &entry : m_channelSequences.value(channel)) {
        if (entry.toMap().value(QStringLiteral("isRunning")).toBool())
            return true;
    }
    return false;
}

QVariantMap ExperimentSequenceStore::runningInfoForChannel(int channel) const
{
    for (const auto &entry : m_channelSequences.value(channel)) {
        const auto seq = entry.toMap();
        if (!seq.value(QStringLiteral("isRunning")).toBool())
            continue;

        const int total = seq.value(QStringLiteral("steps")).toList().size();
        QVariantMap info;
        info.insert(QStringLiteral("channelId"), channel);
        info.insert(QStringLiteral("sequenceName"), seq.value(QStringLiteral("name")));
        info.insert(QStringLiteral("currentStep"), qMax(1, m_runningStepByChannel.value(channel, 1)));
        info.insert(QStringLiteral("totalSteps"), total);
        return info;
    }
    return {};
}

QVariantList ExperimentSequenceStore::runningSequences() const
{
    QVariantList result;
    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        const auto info = runningInfoForChannel(it.key());
        if (!info.isEmpty())
            result.append(info);
    }

    std::sort(result.begin(), result.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("channelId")).toInt()
               < b.toMap().value(QStringLiteral("channelId")).toInt();
    });
    return result;
}

void ExperimentSequenceStore::emitRunningInfoForChannel(int channel)
{
    const auto info = runningInfoForChannel(channel);
    emit sequenceRunningChanged(channel, info);
}

void ExperimentSequenceStore::refreshRunningStepTimer()
{
    const bool shouldRun = !runningSequences().isEmpty();
    if (shouldRun && !m_runningStepTimer.isActive())
        m_runningStepTimer.start();
    else if (!shouldRun && m_runningStepTimer.isActive())
        m_runningStepTimer.stop();
}

void ExperimentSequenceStore::advanceRunningSteps()
{
    bool changed = false;
    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        const int channel = it.key();
        for (const auto &entry : it.value()) {
            const auto seq = entry.toMap();
            if (!seq.value(QStringLiteral("isRunning")).toBool())
                continue;

            const int total = seq.value(QStringLiteral("steps")).toList().size();
            if (total <= 0)
                break;

            const int step = m_runningStepByChannel.value(channel, 1);
            if (step >= total)
                break;

            if (seq.value(QStringLiteral("isPaused")).toBool())
                break;

            m_runningStepByChannel.insert(channel, step + 1);
            changed = true;
            emitRunningInfoForChannel(channel);
            break;
        }
    }

    if (changed) {
        emit runningSequencesChanged();
        emit monitorDataChanged();
    }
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

void ExperimentSequenceStore::renumberSteps(QVariantList &steps) const
{
    for (int i = 0; i < steps.size(); ++i) {
        auto step = steps.at(i).toMap();
        step.insert(QStringLiteral("ns"), i);
        steps[i] = step;
    }
}

QVariantMap ExperimentSequenceStore::findSequenceById(const QString &id) const
{
    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        for (const auto &entry : it.value()) {
            const auto seq = entry.toMap();
            if (seq.value(QStringLiteral("id")).toString() == id)
                return seq;
        }
    }
    return {};
}

QVariantList ExperimentSequenceStore::cloneSteps(const QVariantList &sourceSteps) const
{
    QVariantList steps;
    const qint64 base = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < sourceSteps.size(); ++i) {
        auto step = sourceSteps.at(i).toMap();
        step.insert(QStringLiteral("id"),
                    QStringLiteral("step-%1-%2").arg(base).arg(i));
        steps.append(step);
    }
    renumberSteps(steps);
    return steps;
}

QVariantList ExperimentSequenceStore::allSequencesForCopy() const
{
    QVariantList result;
    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        for (const auto &entry : it.value()) {
            const auto seq = entry.toMap();
            QVariantMap item;
            item.insert(QStringLiteral("id"), seq.value(QStringLiteral("id")));
            item.insert(QStringLiteral("name"), seq.value(QStringLiteral("name")));
            item.insert(QStringLiteral("channelId"), it.key());
            item.insert(QStringLiteral("stepCount"), seq.value(QStringLiteral("steps")).toList().size());
            result.append(item);
        }
    }
    return result;
}

bool ExperimentSequenceStore::createSequence(const QString &name, const QString &copySourceId)
{
    const auto trimmed = name.trimmed();
    if (trimmed.isEmpty())
        return false;

    auto &list = m_channelSequences[m_activeChannel];
    if (list.size() >= maxSequencesPerChannel())
        return false;

    QVariantList steps;
    QVariantMap parameters = makeDefaultParameters();
    if (!copySourceId.isEmpty()) {
        const auto source = findSequenceById(copySourceId);
        if (source.isEmpty())
            return false;
        steps = cloneSteps(source.value(QStringLiteral("steps")).toList());
        const auto sourceParams = source.value(QStringLiteral("parameters")).toMap();
        if (!sourceParams.isEmpty())
            parameters = sourceParams;
    }

    const auto id = QStringLiteral("seq-ch%1-%2").arg(m_activeChannel).arg(QDateTime::currentMSecsSinceEpoch());
    list.append(makeSequence(id, trimmed, m_activeChannel, steps, false, false,
                             QDate::currentDate().toString(Qt::ISODate), parameters));
    m_selectedSequenceIds.insert(m_activeChannel, id);
    persist();
    notifyChannelAndSelection();
    return true;
}

void ExperimentSequenceStore::toggleLock()
{
    const auto id = selectedSequenceId();
    if (id.isEmpty())
        return;

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto seq = list.at(i).toMap();
        if (seq.value(QStringLiteral("id")).toString() != id)
            continue;
        seq.insert(QStringLiteral("isLocked"), !seq.value(QStringLiteral("isLocked")).toBool());
        list[i] = seq;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

void ExperimentSequenceStore::execute()
{
    if (!canExecute())
        return;

    const auto id = selectedSequenceId();
    const auto seq = selectedSequence();
    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() == id) {
            item.insert(QStringLiteral("isRunning"), true);
            item.insert(QStringLiteral("isPaused"), false);
            item.insert(QStringLiteral("isError"), false);
            item.insert(QStringLiteral("errorMsg"), QString());
        } else {
            item.insert(QStringLiteral("isRunning"), false);
            item.insert(QStringLiteral("isPaused"), false);
        }
        list[i] = item;
    }
    m_runningStepByChannel.insert(m_activeChannel, 1);
    persist();
    notifyChannelAndSelection();
    emitRunningInfoForChannel(m_activeChannel);
    emit runningSequencesChanged();
    emit monitorDataChanged();
    refreshRunningStepTimer();
}

void ExperimentSequenceStore::stop()
{
    stopChannel(m_activeChannel);
}

QVariantList ExperimentSequenceStore::channelSequences(int channel) const
{
    return m_channelSequences.value(channel);
}

int ExperimentSequenceStore::runningStepIndex(int channel) const
{
    return qMax(0, m_runningStepByChannel.value(channel, 1) - 1);
}

QVariantMap ExperimentSequenceStore::monitorChannelState(int channel) const
{
    QVariantMap state;
    state.insert(QStringLiteral("channelId"), channel);

    for (const auto &entry : m_channelSequences.value(channel)) {
        const auto seq = entry.toMap();
        const bool running = seq.value(QStringLiteral("isRunning")).toBool();
        const bool error = seq.value(QStringLiteral("isError")).toBool();
        if (!running && !error)
            continue;

        state.insert(QStringLiteral("sequenceName"), seq.value(QStringLiteral("name")));
        state.insert(QStringLiteral("steps"), seq.value(QStringLiteral("steps")));
        state.insert(QStringLiteral("currentStepIndex"), runningStepIndex(channel));
        state.insert(QStringLiteral("isRunning"), running);
        state.insert(QStringLiteral("isPaused"), seq.value(QStringLiteral("isPaused")).toBool());
        state.insert(QStringLiteral("isError"), error);
        state.insert(QStringLiteral("errorMsg"), seq.value(QStringLiteral("errorMsg")).toString());
        return state;
    }

    state.insert(QStringLiteral("sequenceName"), QString());
    state.insert(QStringLiteral("steps"), QVariantList{});
    state.insert(QStringLiteral("currentStepIndex"), 0);
    state.insert(QStringLiteral("isRunning"), false);
    state.insert(QStringLiteral("isPaused"), false);
    state.insert(QStringLiteral("isError"), false);
    state.insert(QStringLiteral("errorMsg"), QString());
    return state;
}

QVariantList ExperimentSequenceStore::allMonitorChannels() const
{
    QVariantList list;
    for (int ch = 0; ch < m_availableChannels; ++ch)
        list.append(monitorChannelState(ch));
    return list;
}

void ExperimentSequenceStore::pauseChannel(int channel)
{
    if (channel < 0 || channel >= m_availableChannels)
        return;

    auto &list = m_channelSequences[channel];
    for (int i = 0; i < list.size(); ++i) {
        auto seq = list.at(i).toMap();
        if (!seq.value(QStringLiteral("isRunning")).toBool())
            continue;
        seq.insert(QStringLiteral("isPaused"), true);
        list[i] = seq;
        persist();
        notifyChannelAndSelection();
        emit runningSequencesChanged();
        emit monitorDataChanged();
        return;
    }
}

void ExperimentSequenceStore::resumeChannel(int channel)
{
    if (channel < 0 || channel >= m_availableChannels)
        return;

    auto &list = m_channelSequences[channel];
    for (int i = 0; i < list.size(); ++i) {
        auto seq = list.at(i).toMap();
        if (!seq.value(QStringLiteral("isRunning")).toBool())
            continue;
        seq.insert(QStringLiteral("isPaused"), false);
        list[i] = seq;
        persist();
        notifyChannelAndSelection();
        emit runningSequencesChanged();
        emit monitorDataChanged();
        return;
    }
}

void ExperimentSequenceStore::stopChannel(int channel)
{
    if (channel < 0 || channel >= m_availableChannels)
        return;

    auto &list = m_channelSequences[channel];
    for (int i = 0; i < list.size(); ++i) {
        auto seq = list.at(i).toMap();
        if (!seq.value(QStringLiteral("isRunning")).toBool())
            continue;
        seq.insert(QStringLiteral("isRunning"), false);
        seq.insert(QStringLiteral("isPaused"), false);
        list[i] = seq;
        m_runningStepByChannel.remove(channel);
        persist();
        notifyChannelAndSelection();
        emit sequenceRunningChanged(channel, {});
        emit runningSequencesChanged();
        emit monitorDataChanged();
        refreshRunningStepTimer();
        return;
    }
}

void ExperimentSequenceStore::moveStep(const QString &stepId, const QString &direction)
{
    const auto id = selectedSequenceId();
    auto seq = selectedSequence();
    if (id.isEmpty() || seq.isEmpty() || seq.value(QStringLiteral("isLocked")).toBool())
        return;

    auto steps = seq.value(QStringLiteral("steps")).toList();
    const int index = [&]() {
        for (int i = 0; i < steps.size(); ++i) {
            if (steps.at(i).toMap().value(QStringLiteral("id")).toString() == stepId)
                return i;
        }
        return -1;
    }();
    if (index < 0)
        return;

    if (direction == QStringLiteral("up") && index > 0)
        steps.swapItemsAt(index, index - 1);
    else if (direction == QStringLiteral("down") && index < steps.size() - 1)
        steps.swapItemsAt(index, index + 1);
    else
        return;

    renumberSteps(steps);
    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() != id)
            continue;
        item.insert(QStringLiteral("steps"), steps);
        list[i] = item;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

void ExperimentSequenceStore::deleteStep(const QString &stepId)
{
    const auto id = selectedSequenceId();
    auto seq = selectedSequence();
    if (id.isEmpty() || seq.isEmpty() || seq.value(QStringLiteral("isLocked")).toBool())
        return;

    auto steps = seq.value(QStringLiteral("steps")).toList();
    QVariantList filtered;
    for (const auto &entry : steps) {
        if (entry.toMap().value(QStringLiteral("id")).toString() != stepId)
            filtered.append(entry);
    }
    renumberSteps(filtered);

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() != id)
            continue;
        item.insert(QStringLiteral("steps"), filtered);
        list[i] = item;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

void ExperimentSequenceStore::addStep(const QString &type,
                                      const QString &itemId,
                                      const QString &name,
                                      const QVariantMap &stepConfig)
{
    const auto id = selectedSequenceId();
    auto seq = selectedSequence();
    if (id.isEmpty() || seq.isEmpty())
        return;

    QVariantMap config = stepConfig;
    if (type == QStringLiteral("loop"))
        config = QVariantMap{{QStringLiteral("loopTo"), 0}, {QStringLiteral("nc"), 0}};
    else if (type == QStringLiteral("wait"))
        config = QVariantMap{{QStringLiteral("waitTime"), 5}, {QStringLiteral("waitCondition"), QStringLiteral("time")}};
    else if (type == QStringLiteral("ti-to"))
        config = QVariantMap{{QStringLiteral("triggerType"), QStringLiteral("TI")},
                             {QStringLiteral("ttlLevel"), QStringLiteral("high")}};

    auto steps = seq.value(QStringLiteral("steps")).toList();
    const auto stepId = QStringLiteral("step-%1").arg(QDateTime::currentMSecsSinceEpoch());
    steps.append(makeStep(stepId, steps.size(), type, name.isEmpty() ? QStringLiteral("未命名步骤") : name,
                          type == QStringLiteral("method") ? itemId : QString(), config));

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() != id)
            continue;
        item.insert(QStringLiteral("steps"), steps);
        list[i] = item;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

void ExperimentSequenceStore::updateStepConfig(const QString &stepId, const QVariantMap &config)
{
    const auto id = selectedSequenceId();
    auto seq = selectedSequence();
    if (id.isEmpty() || seq.isEmpty())
        return;

    auto steps = seq.value(QStringLiteral("steps")).toList();
    for (int i = 0; i < steps.size(); ++i) {
        auto step = steps.at(i).toMap();
        if (step.value(QStringLiteral("id")).toString() != stepId)
            continue;
        step.insert(QStringLiteral("config"), config);
        steps[i] = step;
        break;
    }

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() != id)
            continue;
        item.insert(QStringLiteral("steps"), steps);
        list[i] = item;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

void ExperimentSequenceStore::renameSequence(const QString &name)
{
    const auto trimmed = name.trimmed();
    const auto id = selectedSequenceId();
    if (id.isEmpty() || trimmed.isEmpty())
        return;

    auto seq = selectedSequence();
    if (seq.isEmpty() || seq.value(QStringLiteral("isLocked")).toBool())
        return;

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() != id)
            continue;
        item.insert(QStringLiteral("name"), trimmed);
        list[i] = item;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

void ExperimentSequenceStore::updateParameters(const QVariantMap &parameters)
{
    const auto id = selectedSequenceId();
    if (id.isEmpty())
        return;

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto item = list.at(i).toMap();
        if (item.value(QStringLiteral("id")).toString() != id)
            continue;
        item.insert(QStringLiteral("parameters"), parameters);
        list[i] = item;
        persist();
        notifyChannelAndSelection();
        return;
    }
}

QVariantList ExperimentSequenceStore::sequenceModules() const
{
    return QVariantList{
        QVariantMap{{QStringLiteral("id"), QStringLiteral("wait")},
                    {QStringLiteral("name"), QStringLiteral("Wait 等待")},
                    {QStringLiteral("description"), QStringLiteral("定时等待或等待前序稳定")},
                    {QStringLiteral("icon"), QStringLiteral("clock")},
                    {QStringLiteral("color"), QStringLiteral("accent")}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("loop")},
                    {QStringLiteral("name"), QStringLiteral("Loop 循环")},
                    {QStringLiteral("description"), QStringLiteral("循环跳转，可嵌套多层")},
                    {QStringLiteral("icon"), QStringLiteral("repeat")},
                    {QStringLiteral("color"), QStringLiteral("warning")}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("pause")},
                    {QStringLiteral("name"), QStringLiteral("Pause 暂停")},
                    {QStringLiteral("description"), QStringLiteral("运行中暂停待手动恢复")},
                    {QStringLiteral("icon"), QStringLiteral("pause")},
                    {QStringLiteral("color"), QStringLiteral("secondary")}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("ti-to")},
                    {QStringLiteral("name"), QStringLiteral("TI/TO 触发")},
                    {QStringLiteral("description"), QStringLiteral("TTL电平联动外接仪器")},
                    {QStringLiteral("icon"), QStringLiteral("zap")},
                    {QStringLiteral("color"), QStringLiteral("success")}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("step")},
                    {QStringLiteral("name"), QStringLiteral("Step 阶跃函数")},
                    {QStringLiteral("description"), QStringLiteral("施加电位/电流阶跃控制信号")},
                    {QStringLiteral("icon"), QStringLiteral("lineChart")},
                    {QStringLiteral("color"), QStringLiteral("primary")}},
    };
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
