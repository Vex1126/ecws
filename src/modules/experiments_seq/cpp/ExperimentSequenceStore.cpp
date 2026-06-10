#include "ExperimentSequenceStore.h"

#include <QtCore/QDate>
#include <QtCore/QDateTime>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QSettings>
#include <QtCore/QStandardPaths>
#include <QtQml/QQmlEngine>

namespace Ms {

namespace {

constexpr auto kGroup = "experiments_seq";

QVariantMap variantMapFromJson(const QJsonObject &obj)
{
    QVariantMap map;
    for (auto it = obj.begin(); it != obj.end(); ++it)
        map.insert(it.key(), it.value().toVariant());
    return map;
}

QJsonObject variantMapToJson(const QVariantMap &map)
{
    QJsonObject obj;
    for (auto it = map.cbegin(); it != map.cend(); ++it)
        obj.insert(it.key(), QJsonValue::fromVariant(it.value()));
    return obj;
}

QVariantList variantListFromJsonArray(const QJsonArray &arr)
{
    QVariantList list;
    for (const auto &value : arr)
        list.append(value.toObject().toVariantMap());
    return list;
}

} // namespace

ExperimentSequenceStore::ExperimentSequenceStore(QObject *parent)
    : QObject(parent)
{
    loadPersistedData();
    if (m_channelSequences.isEmpty())
        initDefaultData();
}

ExperimentSequenceStore *ExperimentSequenceStore::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    auto *store = new ExperimentSequenceStore();
    engine->setObjectOwnership(store, QQmlEngine::CppOwnership);
    return store;
}

QVariantMap ExperimentSequenceStore::makeDefaultParameters() const
{
    QVariantMap p;
    p.insert(QStringLiteral("cellType"), QStringLiteral("standard"));
    p.insert(QStringLiteral("electrodeArea"), 1.0);
    p.insert(QStringLiteral("cellVolume"), 50);
    p.insert(QStringLiteral("referenceElectrode"), QStringLiteral("SCE"));
    p.insert(QStringLiteral("iRCompensation"), false);
    p.insert(QStringLiteral("compensationLevel"), 85);
    p.insert(QStringLiteral("dataSmoothing"), false);
    p.insert(QStringLiteral("smoothingPoints"), 5);
    p.insert(QStringLiteral("autoSave"), true);
    p.insert(QStringLiteral("saveInterval"), 300);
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
    seq.insert(QStringLiteral("createdAt"), createdAt);
    seq.insert(QStringLiteral("parameters"), parameters);
    return seq;
}

void ExperimentSequenceStore::initDefaultData()
{
    const auto params1 = makeDefaultParameters();
    auto params2 = makeDefaultParameters();
    params2.insert(QStringLiteral("cellType"), QStringLiteral("micro"));
    params2.insert(QStringLiteral("electrodeArea"), 0.5);
    params2.insert(QStringLiteral("cellVolume"), 10);
    params2.insert(QStringLiteral("referenceElectrode"), QStringLiteral("Ag/AgCl"));
    params2.insert(QStringLiteral("iRCompensation"), true);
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
    emit activeChannelChanged();
    emit channelDataChanged();
    emit selectionChanged();
}

void ExperimentSequenceStore::selectSequence(const QString &sequenceId)
{
    m_selectedSequenceIds.insert(m_activeChannel, sequenceId);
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

bool ExperimentSequenceStore::createSequence(const QString &name)
{
    const auto trimmed = name.trimmed();
    if (trimmed.isEmpty())
        return false;

    auto &list = m_channelSequences[m_activeChannel];
    if (list.size() >= maxSequencesPerChannel())
        return false;

    const auto id = QStringLiteral("seq-ch%1-%2").arg(m_activeChannel).arg(QDateTime::currentMSecsSinceEpoch());
    list.append(makeSequence(id, trimmed, m_activeChannel, {}, false, false,
                             QDate::currentDate().toString(Qt::ISODate), makeDefaultParameters()));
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
        if (item.value(QStringLiteral("id")).toString() == id)
            item.insert(QStringLiteral("isRunning"), true);
        else
            item.insert(QStringLiteral("isRunning"), false);
        list[i] = item;
    }
    persist();
    notifyChannelAndSelection();

    QVariantMap running;
    running.insert(QStringLiteral("channelId"), m_activeChannel);
    running.insert(QStringLiteral("sequenceName"), seq.value(QStringLiteral("name")));
    running.insert(QStringLiteral("currentStep"), 1);
    running.insert(QStringLiteral("totalSteps"), seq.value(QStringLiteral("steps")).toList().size());
    emit sequenceRunningChanged(m_activeChannel, running);
}

void ExperimentSequenceStore::stop()
{
    const auto id = selectedSequenceId();
    if (id.isEmpty())
        return;

    auto &list = m_channelSequences[m_activeChannel];
    for (int i = 0; i < list.size(); ++i) {
        auto seq = list.at(i).toMap();
        if (seq.value(QStringLiteral("id")).toString() != id)
            continue;
        if (!seq.value(QStringLiteral("isRunning")).toBool())
            return;
        seq.insert(QStringLiteral("isRunning"), false);
        list[i] = seq;
        persist();
        notifyChannelAndSelection();
        emit sequenceRunningChanged(m_activeChannel, {});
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

void ExperimentSequenceStore::addStep(const QString &type, const QString &itemId, const QString &name)
{
    const auto id = selectedSequenceId();
    auto seq = selectedSequence();
    if (id.isEmpty() || seq.isEmpty())
        return;

    QVariantMap config;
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
    };
}

QVariantList ExperimentSequenceStore::systemMethods() const
{
    const auto m = [](const char *id, const char *name, const char *nameEn, const char *cat) {
        return QVariantMap{{QStringLiteral("id"), QString::fromUtf8(id)},
                           {QStringLiteral("name"), QString::fromUtf8(name)},
                           {QStringLiteral("nameEn"), QString::fromUtf8(nameEn)},
                           {QStringLiteral("category"), QString::fromUtf8(cat)},
                           {QStringLiteral("type"), QStringLiteral("system")}};
    };
    return QVariantList{
        m("SYS-001", "循环伏安法", "CV", "伏安法"),
        m("SYS-002", "线性扫描伏安法", "LSV", "伏安法"),
        m("SYS-006", "计时电流法", "CA", "计时法"),
        m("SYS-023", "开路电压 - 时间曲线", "OCPT", "计时法"),
        m("SYS-027", "交流阻抗测量", "IMP", "阻抗法"),
        m("SYS-003", "Tafel 图", "TAFEL", "伏安法"),
        m("SYS-008", "差分脉冲伏安法", "DPV", "脉冲法"),
        m("SYS-031", "电化学噪声测量", "ECN", "噪声法"),
    };
}

QVariantList ExperimentSequenceStore::customMethods() const
{
    return QVariantList{
        QVariantMap{{QStringLiteral("id"), QStringLiteral("USR-001")},
                    {QStringLiteral("name"), QStringLiteral("锂电池快速筛选")},
                    {QStringLiteral("nameEn"), QStringLiteral("Li-Battery Quick Screen")},
                    {QStringLiteral("category"), QStringLiteral("自定义")},
                    {QStringLiteral("type"), QStringLiteral("custom")}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("USR-002")},
                    {QStringLiteral("name"), QStringLiteral("腐蚀评估组合")},
                    {QStringLiteral("nameEn"), QStringLiteral("Corrosion Assessment")},
                    {QStringLiteral("category"), QStringLiteral("自定义")},
                    {QStringLiteral("type"), QStringLiteral("custom")}},
    };
}

QVariantList ExperimentSequenceStore::filteredMethods(const QString &searchQuery) const
{
    QVariantList all = systemMethods();
    for (const auto &item : customMethods())
        all.append(item);

    const auto q = searchQuery.trimmed().toLower();
    if (q.isEmpty())
        return all;

    QVariantList result;
    for (const auto &entry : all) {
        const auto method = entry.toMap();
        if (method.value(QStringLiteral("name")).toString().toLower().contains(q)
            || method.value(QStringLiteral("nameEn")).toString().toLower().contains(q)
            || method.value(QStringLiteral("category")).toString().toLower().contains(q)) {
            result.append(method);
        }
    }
    return result;
}

void ExperimentSequenceStore::persist()
{
    QJsonObject root;
    QJsonObject channels;
    for (auto it = m_channelSequences.cbegin(); it != m_channelSequences.cend(); ++it) {
        QJsonArray arr;
        for (const auto &entry : it.value())
            arr.append(variantMapToJson(entry.toMap()));
        channels.insert(QString::number(it.key()), arr);
    }
    root.insert(QStringLiteral("channelSequences"), channels);

    QJsonObject selected;
    for (auto it = m_selectedSequenceIds.cbegin(); it != m_selectedSequenceIds.cend(); ++it)
        selected.insert(QString::number(it.key()), it.value());
    root.insert(QStringLiteral("selectedSequenceIds"), selected);
    root.insert(QStringLiteral("activeChannel"), m_activeChannel);

    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    settings.setValue(QStringLiteral("%1/data").arg(kGroup),
                      QString::fromUtf8(QJsonDocument(root).toJson(QJsonDocument::Compact)));
}

void ExperimentSequenceStore::loadPersistedData()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    const auto raw = settings.value(QStringLiteral("%1/data").arg(kGroup)).toString();
    if (raw.isEmpty())
        return;

    const auto doc = QJsonDocument::fromJson(raw.toUtf8());
    if (!doc.isObject())
        return;

    const auto root = doc.object();
    m_activeChannel = root.value(QStringLiteral("activeChannel")).toInt(0);

    m_channelSequences.clear();
    const auto channels = root.value(QStringLiteral("channelSequences")).toObject();
    for (auto it = channels.begin(); it != channels.end(); ++it)
        m_channelSequences.insert(it.key().toInt(), variantListFromJsonArray(it.value().toArray()));

    m_selectedSequenceIds.clear();
    const auto selected = root.value(QStringLiteral("selectedSequenceIds")).toObject();
    for (auto it = selected.begin(); it != selected.end(); ++it)
        m_selectedSequenceIds.insert(it.key().toInt(), it.value().toString());
}

} // namespace Ms
