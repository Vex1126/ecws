#include "ExperimentSequenceStore.h"

#include <algorithm>

namespace Ms {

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

void ExperimentSequenceStore::execute()
{
    if (!canExecute())
        return;

    const auto id = selectedSequenceId();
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

} // namespace Ms
