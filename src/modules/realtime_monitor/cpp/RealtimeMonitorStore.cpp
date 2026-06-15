#include "RealtimeMonitorStore.h"

#include <QtCore/QDateTime>

namespace Ms {

RealtimeMonitorStore::RealtimeMonitorStore(QObject *parent)
    : QObject(parent)
{
    m_chartSettings.insert(QStringLiteral("zoom"), 1.0);
    m_chartSettings.insert(QStringLiteral("darkBg"), false);
    m_chartSettings.insert(QStringLiteral("fontSize"), 11);
    m_chartSettings.insert(QStringLiteral("showGrid"), true);
}

RealtimeMonitorStore *RealtimeMonitorStore::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    auto *store = new RealtimeMonitorStore();
    engine->setObjectOwnership(store, QQmlEngine::CppOwnership);
    return store;
}

void RealtimeMonitorStore::setActiveChannel(int channel)
{
    if (m_activeChannel == channel)
        return;
    m_activeChannel = channel;
    emit activeChannelChanged();
    emit monitorDataChanged();
    emit channelLogsChanged();
}

void RealtimeMonitorStore::setMonitorChannels(const QVariantList &channels)
{
    if (m_monitorChannels == channels)
        return;
    m_monitorChannels = channels;
    emit monitorDataChanged();
}

QVariantList RealtimeMonitorStore::monitorChannels() const
{
    return m_monitorChannels;
}

QVariantMap RealtimeMonitorStore::activeChannelState() const
{
    for (const auto &entry : m_monitorChannels) {
        const auto state = entry.toMap();
        if (state.value(QStringLiteral("channelId")).toInt() == m_activeChannel)
            return state;
    }
    return QVariantMap{
        {QStringLiteral("channelId"), m_activeChannel},
        {QStringLiteral("sequenceName"), QString()},
        {QStringLiteral("steps"), QVariantList{}},
        {QStringLiteral("currentStepIndex"), 0},
        {QStringLiteral("isRunning"), false},
        {QStringLiteral("isPaused"), false},
        {QStringLiteral("isError"), false},
        {QStringLiteral("errorMsg"), QString()},
    };
}

QVariantList RealtimeMonitorStore::channelLogs() const
{
    return m_channelLogs.value(m_activeChannel);
}

QVariantMap RealtimeMonitorStore::chartSettings() const
{
    return m_chartSettings;
}

void RealtimeMonitorStore::setChartSettings(const QVariantMap &settings)
{
    m_chartSettings = settings;
    emit chartSettingsChanged();
}

void RealtimeMonitorStore::patchChartSettings(const QVariantMap &patch)
{
    for (auto it = patch.cbegin(); it != patch.cend(); ++it)
        m_chartSettings.insert(it.key(), it.value());
    emit chartSettingsChanged();
}

void RealtimeMonitorStore::addLog(int channelId, const QString &message)
{
    const auto ts = QDateTime::currentDateTime().toString(QStringLiteral("HH:mm:ss"));
    auto &logs = m_channelLogs[channelId];
    logs.append(QStringLiteral("%1 · %2").arg(ts, message));
    if (logs.size() > 50)
        logs = logs.mid(logs.size() - 50);
    emit channelLogsChanged();
}

void RealtimeMonitorStore::clearLogs(int channelId)
{
    m_channelLogs.remove(channelId);
    emit channelLogsChanged();
}

void RealtimeMonitorStore::seedDemoLogs()
{
    m_channelLogs.insert(0, QVariantList{
        QStringLiteral("OCP 测量完成，稳态电位 0.412 V"),
        QStringLiteral("iR 补偿完成，Rs = 3.2 Ω，补偿比例 85%"),
        QStringLiteral("开始执行 CV 扫描，扫速 50 mV/s"),
    });
    m_channelLogs.insert(1, QVariantList{
        QStringLiteral("OCP 测量完成，稳态电位 0.387 V"),
        QStringLiteral("❗ 异常中断：iR 补偿失败，实测 Rs 超出合理范围（检测值 382 Ω）"),
    });

    QVariantList demoSteps;
    demoSteps.append(QVariantMap{
        {QStringLiteral("id"), QStringLiteral("demo-s1")},
        {QStringLiteral("ns"), 0},
        {QStringLiteral("type"), QStringLiteral("method")},
        {QStringLiteral("methodId"), QStringLiteral("PRE-001")},
        {QStringLiteral("name"), QStringLiteral("开路电位测量 (OCP)")},
    });
    demoSteps.append(QVariantMap{
        {QStringLiteral("id"), QStringLiteral("demo-s2")},
        {QStringLiteral("ns"), 1},
        {QStringLiteral("type"), QStringLiteral("method")},
        {QStringLiteral("methodId"), QStringLiteral("PRE-002")},
        {QStringLiteral("name"), QStringLiteral("iR 降补偿")},
    });
    demoSteps.append(QVariantMap{
        {QStringLiteral("id"), QStringLiteral("demo-s3")},
        {QStringLiteral("ns"), 2},
        {QStringLiteral("type"), QStringLiteral("method")},
        {QStringLiteral("methodId"), QStringLiteral("SYS-001")},
        {QStringLiteral("name"), QStringLiteral("循环伏安法 (CV)")},
    });
    demoSteps.append(QVariantMap{
        {QStringLiteral("id"), QStringLiteral("demo-s4")},
        {QStringLiteral("ns"), 3},
        {QStringLiteral("type"), QStringLiteral("wait")},
        {QStringLiteral("name"), QStringLiteral("Wait 等待")},
        {QStringLiteral("config"), QVariantMap{
            {QStringLiteral("waitTime"), 30},
            {QStringLiteral("waitCondition"), QStringLiteral("time")},
        }},
    });
    demoSteps.append(QVariantMap{
        {QStringLiteral("id"), QStringLiteral("demo-s5")},
        {QStringLiteral("ns"), 4},
        {QStringLiteral("type"), QStringLiteral("method")},
        {QStringLiteral("methodId"), QStringLiteral("SYS-027")},
        {QStringLiteral("name"), QStringLiteral("交流阻抗测量 (IMP)")},
    });
    demoSteps.append(QVariantMap{
        {QStringLiteral("id"), QStringLiteral("demo-s6")},
        {QStringLiteral("ns"), 5},
        {QStringLiteral("type"), QStringLiteral("loop")},
        {QStringLiteral("name"), QStringLiteral("Loop 循环")},
        {QStringLiteral("config"), QVariantMap{
            {QStringLiteral("loopTo"), 2},
            {QStringLiteral("nc"), 4},
        }},
    });

    QVariantList channels;
    for (int ch = 0; ch < 3; ++ch) {
        if (ch == 0) {
            channels.append(QVariantMap{
                {QStringLiteral("channelId"), 0},
                {QStringLiteral("sequenceName"), QStringLiteral("标准电池测试序列")},
                {QStringLiteral("steps"), demoSteps},
                {QStringLiteral("currentStepIndex"), 2},
                {QStringLiteral("isRunning"), true},
                {QStringLiteral("isPaused"), false},
                {QStringLiteral("isError"), false},
                {QStringLiteral("errorMsg"), QString()},
            });
        } else if (ch == 1) {
            channels.append(QVariantMap{
                {QStringLiteral("channelId"), 1},
                {QStringLiteral("sequenceName"), QStringLiteral("腐蚀评估组合")},
                {QStringLiteral("steps"), demoSteps.mid(0, 2)},
                {QStringLiteral("currentStepIndex"), 1},
                {QStringLiteral("isRunning"), false},
                {QStringLiteral("isPaused"), false},
                {QStringLiteral("isError"), true},
                {QStringLiteral("errorMsg"), QStringLiteral("iR 补偿失败：实测 Rs 超出合理范围（检测值 382 Ω）")},
            });
        } else {
            channels.append(QVariantMap{
                {QStringLiteral("channelId"), ch},
                {QStringLiteral("sequenceName"), QString()},
                {QStringLiteral("steps"), QVariantList{}},
                {QStringLiteral("currentStepIndex"), 0},
                {QStringLiteral("isRunning"), false},
                {QStringLiteral("isPaused"), false},
                {QStringLiteral("isError"), false},
                {QStringLiteral("errorMsg"), QString()},
            });
        }
    }
    setMonitorChannels(channels);
    emit channelLogsChanged();
}

} // namespace Ms
