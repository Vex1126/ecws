#include "ExperimentSequenceStore.h"

#include <QtCore/QDate>
#include <QtCore/QDateTime>

namespace Ms {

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

} // namespace Ms
