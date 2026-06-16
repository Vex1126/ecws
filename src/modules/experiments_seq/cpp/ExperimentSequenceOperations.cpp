#include "ExperimentSequenceStore.h"

#include "ExperimentSequenceStorePrivate.h"

#include <QtCore/QDate>
#include <QtCore/QDateTime>

namespace Ms {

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

} // namespace Ms
