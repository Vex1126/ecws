#include "ExperimentSequenceStore.h"

#include "ExperimentSequenceStorePrivate.h"

#include <QtCore/QDate>
#include <QtCore/QDateTime>
#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QStandardPaths>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QRegularExpression>
#include <QtCore/QSet>
#include <QtCore/QUrl>
#include <QtGui/QDesktopServices>

namespace Ms {

namespace {

QString escapeHtml(const QString &text)
{
    QString out = text;
    out.replace(QLatin1Char('&'), QStringLiteral("&amp;"));
    out.replace(QLatin1Char('<'), QStringLiteral("&lt;"));
    out.replace(QLatin1Char('>'), QStringLiteral("&gt;"));
    out.replace(QLatin1Char('"'), QStringLiteral("&quot;"));
    out.replace(QLatin1Char('\''), QStringLiteral("&#39;"));
    return out;
}

QString configLabel(const QString &key)
{
    static const QHash<QString, QString> labels = {
        {QStringLiteral("stabilityThreshold"), QStringLiteral("电位稳定阈值 (mV)")},
        {QStringLiteral("stabilityDuration"), QStringLiteral("判稳观测时长 (s)")},
        {QStringLiteral("maxDuration"), QStringLiteral("最长静置时间 (s)")},
        {QStringLiteral("filterPotential"), QStringLiteral("电位滤波")},
        {QStringLiteral("filterCurrent"), QStringLiteral("电流转换滤波")},
        {QStringLiteral("filterSignal"), QStringLiteral("信号滤波")},
        {QStringLiteral("testEAuto"), QStringLiteral("测试电位自动")},
        {QStringLiteral("testE"), QStringLiteral("测试电位 (V)")},
        {QStringLiteral("stepAmp"), QStringLiteral("阶跃振幅 (V)")},
        {QStringLiteral("compensationPct"), QStringLiteral("补偿比例 (%)")},
        {QStringLiteral("overshoot"), QStringLiteral("过冲 (%)")},
        {QStringLiteral("scope"), QStringLiteral("生效范围")},
        {QStringLiteral("calcMode"), QStringLiteral("运算模式")},
        {QStringLiteral("manualRs"), QStringLiteral("手动 Rs (Ω)")},
        {QStringLiteral("rsMin"), QStringLiteral("Rs 下限 (Ω)")},
        {QStringLiteral("rsMax"), QStringLiteral("Rs 上限 (Ω)")},
        {QStringLiteral("oscillationCheck"), QStringLiteral("振荡判定")},
        {QStringLiteral("failAction"), QStringLiteral("失败动作")},
        {QStringLiteral("galvanoMode"), QStringLiteral("恒电流模式")},
        {QStringLiteral("initE"), QStringLiteral("起始电位 (V)")},
        {QStringLiteral("initT"), QStringLiteral("持续时间 (s)")},
        {QStringLiteral("step1Val"), QStringLiteral("阶跃值 1")},
        {QStringLiteral("step1T"), QStringLiteral("阶跃时间 1 (s)")},
        {QStringLiteral("step2Val"), QStringLiteral("阶跃值 2")},
        {QStringLiteral("step2T"), QStringLiteral("阶跃时间 2 (s)")},
        {QStringLiteral("stepCount"), QStringLiteral("阶跃段数")},
        {QStringLiteral("step1V"), QStringLiteral("第 1 步电压 (V)")},
        {QStringLiteral("step2V"), QStringLiteral("第 2 步电压 (V)")},
        {QStringLiteral("step3V"), QStringLiteral("第 3 步电压 (V)")},
        {QStringLiteral("step3T"), QStringLiteral("第 3 步时长 (s)")},
        {QStringLiteral("stirring"), QStringLiteral("搅拌开启")},
        {QStringLiteral("rpm"), QStringLiteral("转速 (rpm)")},
        {QStringLiteral("rotDeposition"), QStringLiteral("沉积时旋转")},
        {QStringLiteral("rotRest"), QStringLiteral("静置时旋转")},
        {QStringLiteral("rotRun"), QStringLiteral("运行时旋转")},
        {QStringLiteral("rotInterval"), QStringLiteral("间隔时旋转")},
        {QStringLiteral("waitTime"), QStringLiteral("等待时间 (s)")},
        {QStringLiteral("waitCondition"), QStringLiteral("等待条件")},
        {QStringLiteral("loopTo"), QStringLiteral("跳转目标 Ns")},
        {QStringLiteral("nc"), QStringLiteral("额外重复次数")},
        {QStringLiteral("loopPrompt"), QStringLiteral("运行前提示")},
        {QStringLiteral("loopInterval"), QStringLiteral("运行间隔 (s)")},
        {QStringLiteral("triggerType"), QStringLiteral("触发类型")},
        {QStringLiteral("ttlLevel"), QStringLiteral("TTL 电平")},
        {QStringLiteral("remark"), QStringLiteral("备注信息")},
    };
    return labels.value(key, key);
}

QString paramLabel(const QString &key)
{
    static const QHash<QString, QString> labels = {
        {QStringLiteral("electrodeSystem"), QStringLiteral("电极体系")},
        {QStringLiteral("useInternalCircuit"), QStringLiteral("使用内部模拟电路")},
        {QStringLiteral("dataSmoothing"), QStringLiteral("数据平滑")},
        {QStringLiteral("smoothingPoints"), QStringLiteral("平滑点数")},
        {QStringLiteral("autoSave"), QStringLiteral("自动保存")},
        {QStringLiteral("saveInterval"), QStringLiteral("保存间隔 (s)")},
        {QStringLiteral("dataFormat"), QStringLiteral("数据存储格式")},
        {QStringLiteral("recordEnvParams"), QStringLiteral("记录环境参数")},
        {QStringLiteral("generateReport"), QStringLiteral("生成实验报告")},
    };
    return labels.value(key, key);
}

QString formatConfigValue(const QString &key, const QVariant &value)
{
    if (!value.isValid() || value.isNull())
        return QStringLiteral("—");
    if (value.typeId() == QMetaType::Bool)
        return value.toBool() ? QStringLiteral("是") : QStringLiteral("否");
    if (key == QStringLiteral("scope")) {
        const auto v = value.toString();
        if (v == QStringLiteral("once"))
            return QStringLiteral("单次");
        if (v == QStringLiteral("always"))
            return QStringLiteral("始终");
        if (v == QStringLiteral("measure_only"))
            return QStringLiteral("仅测量不补偿");
    }
    if (key == QStringLiteral("calcMode"))
        return value.toString() == QStringLiteral("auto") ? QStringLiteral("自动") : QStringLiteral("手动");
    if (key == QStringLiteral("failAction")) {
        const auto v = value.toString();
        if (v == QStringLiteral("abort"))
            return QStringLiteral("终止序列");
        if (v == QStringLiteral("skip"))
            return QStringLiteral("关闭补偿");
        if (v == QStringLiteral("retry"))
            return QStringLiteral("重试机制");
    }
    if (key == QStringLiteral("waitCondition"))
        return value.toString() == QStringLiteral("stable") ? QStringLiteral("等待稳定") : QStringLiteral("定时等待");
    if (key == QStringLiteral("loopPrompt"))
        return value.toString() == QStringLiteral("manual") ? QStringLiteral("手动模式") : QStringLiteral("无提示");
    if (key == QStringLiteral("electrodeSystem"))
        return value.toString() == QStringLiteral("4-electrode") ? QStringLiteral("四电极") : QStringLiteral("三电极");
    if (key == QStringLiteral("dataFormat"))
        return value.toString().toUpper();
    return value.toString();
}

QString stepTypeLabel(const QString &type)
{
    static const QHash<QString, QString> labels = {
        {QStringLiteral("method"), QStringLiteral("方法")},
        {QStringLiteral("wait"), QStringLiteral("Wait 等待")},
        {QStringLiteral("loop"), QStringLiteral("Loop 循环")},
        {QStringLiteral("pause"), QStringLiteral("Pause 暂停")},
        {QStringLiteral("ti-to"), QStringLiteral("TI/TO 触发")},
        {QStringLiteral("step"), QStringLiteral("Step 阶跃函数")},
    };
    return labels.value(type, type);
}

QString uniqueSequenceName(const QVariantList &existing, const QString &baseName)
{
    QSet<QString> names;
    for (const auto &entry : existing) {
        const auto seq = entry.toMap();
        names.insert(seq.value(QStringLiteral("name")).toString());
    }

    QString name = baseName.trimmed();
    if (name.isEmpty())
        name = QStringLiteral("导入序列");

    if (!names.contains(name))
        return name;

    const QString stem = name;
    for (int n = 1; n < 1000; ++n) {
        const QString candidate = QStringLiteral("%1 (%2)").arg(stem).arg(n);
        if (!names.contains(candidate))
            return candidate;
    }
    return QStringLiteral("%1 (%2)").arg(stem).arg(QDateTime::currentMSecsSinceEpoch());
}

QVariantMap sanitizeImportedSequence(const QVariantMap &src, int channelId, const QString &name)
{
    const qint64 stamp = QDateTime::currentMSecsSinceEpoch();
    const auto rawSteps = src.value(QStringLiteral("steps")).toList();
    QVariantList steps;
    steps.reserve(rawSteps.size());

    for (int i = 0; i < rawSteps.size(); ++i) {
        const auto s = rawSteps.at(i).toMap();
        QVariantMap step;
        step.insert(QStringLiteral("id"),
                    QStringLiteral("step-%1-%2-%3")
                        .arg(stamp)
                        .arg(i)
                        .arg(QDateTime::currentMSecsSinceEpoch() % 100000));
        step.insert(QStringLiteral("ns"), i);
        step.insert(QStringLiteral("type"),
                    s.value(QStringLiteral("type"), QStringLiteral("method")).toString());
        step.insert(QStringLiteral("name"),
                    s.value(QStringLiteral("name"), QStringLiteral("未命名步骤")).toString());
        if (s.contains(QStringLiteral("methodId")))
            step.insert(QStringLiteral("methodId"), s.value(QStringLiteral("methodId")));
        if (s.contains(QStringLiteral("config")))
            step.insert(QStringLiteral("config"), s.value(QStringLiteral("config")));
        steps.append(step);
    }

    auto parameters = src.value(QStringLiteral("parameters")).toMap();
    if (parameters.isEmpty())
        parameters = ExperimentSequenceStore::instance()->defaultParameters();

    QVariantMap imported;
    imported.insert(QStringLiteral("id"), QStringLiteral("seq-ch%1-%2").arg(channelId).arg(stamp));
    imported.insert(QStringLiteral("name"), name);
    imported.insert(QStringLiteral("channelId"), channelId);
    imported.insert(QStringLiteral("steps"), steps);
    imported.insert(QStringLiteral("isLocked"), false);
    imported.insert(QStringLiteral("isRunning"), false);
    imported.insert(QStringLiteral("isPaused"), false);
    imported.insert(QStringLiteral("isError"), false);
    imported.insert(QStringLiteral("errorMsg"), QString());
    imported.insert(QStringLiteral("createdAt"), QDate::currentDate().toString(Qt::ISODate));
    imported.insert(QStringLiteral("parameters"), parameters);
    return imported;
}

QString buildPrintHtml(const QVariantMap &seq)
{
    const auto steps = seq.value(QStringLiteral("steps")).toList();
    const auto parameters = seq.value(QStringLiteral("parameters")).toMap();
    const QString dateStr = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));

    QString paramRows;
    if (parameters.isEmpty()) {
        paramRows = QStringLiteral("<tr><td class=\"v\" colspan=\"2\">（未配置序列参数）</td></tr>");
    } else {
        for (auto it = parameters.cbegin(); it != parameters.cend(); ++it) {
            paramRows += QStringLiteral("<tr><td class=\"k\">%1</td><td class=\"v\">%2</td></tr>")
                             .arg(escapeHtml(paramLabel(it.key())),
                                  escapeHtml(formatConfigValue(it.key(), it.value())));
        }
    }

    QString stepBlocks;
    for (const auto &entry : steps) {
        const auto step = entry.toMap();
        const QString type = step.value(QStringLiteral("type")).toString();
        const QString title = step.value(QStringLiteral("name")).toString();
        const auto config = step.value(QStringLiteral("config")).toMap();

        QString cfgRows;
        if (config.isEmpty()) {
            cfgRows = QStringLiteral("<tr><td class=\"v\" colspan=\"2\">（采用默认参数，未单独配置）</td></tr>");
        } else {
            for (auto it = config.cbegin(); it != config.cend(); ++it) {
                cfgRows += QStringLiteral("<tr><td class=\"k\">%1</td><td class=\"v\">%2</td></tr>")
                               .arg(escapeHtml(configLabel(it.key())),
                                    escapeHtml(formatConfigValue(it.key(), it.value())));
            }
        }

        const QString methodId = step.value(QStringLiteral("methodId")).toString();
        stepBlocks += QStringLiteral(
                          "<div class=\"step\"><div class=\"step-head\">"
                          "<span class=\"ns\">Ns%1</span>"
                          "<span class=\"step-title\">%2</span>"
                          "<span class=\"badge\">%3</span>%4"
                          "</div><table class=\"tbl\"><tbody>%5</tbody></table></div>")
                          .arg(step.value(QStringLiteral("ns")).toInt())
                          .arg(escapeHtml(title))
                          .arg(escapeHtml(stepTypeLabel(type)))
                          .arg(methodId.isEmpty()
                                   ? QString()
                                   : QStringLiteral("<span class=\"mid\">%1</span>").arg(escapeHtml(methodId)))
                          .arg(cfgRows);
    }

    const QString name = seq.value(QStringLiteral("name")).toString();
    const int channelId = seq.value(QStringLiteral("channelId")).toInt();
    return QStringLiteral(
               "<!DOCTYPE html><html lang=\"zh-CN\"><head><meta charset=\"utf-8\"/>"
               "<title>%1 - 实验序列</title>"
               "<style>"
               "* { box-sizing: border-box; }"
               "body { font-family: \"Microsoft YaHei\", sans-serif; color: #1d2129; margin: 32px; font-size: 13px; }"
               "h1 { font-size: 20px; margin: 0 0 4px; }"
               ".sub { color: #86909c; font-size: 12px; margin-bottom: 20px; }"
               "h2 { font-size: 15px; margin: 24px 0 8px; padding-bottom: 6px; border-bottom: 2px solid #206DB1; color: #206DB1; }"
               "table.tbl { width: 100%; border-collapse: collapse; margin-top: 6px; }"
               "table.tbl td { border: 1px solid #e8e8e8; padding: 5px 10px; vertical-align: top; }"
               "td.k { width: 45%; color: #4e5969; background: #f7f8fa; }"
               "td.v { color: #1d2129; }"
               ".step { margin-bottom: 14px; page-break-inside: avoid; }"
               ".step-head { display: flex; align-items: center; gap: 8px; margin-bottom: 2px; }"
               ".ns { font-family: monospace; background: #206DB1; color: #fff; padding: 1px 7px; border-radius: 4px; font-size: 12px; }"
               ".step-title { font-weight: 600; font-size: 14px; }"
               ".badge { border: 1px solid #c9cdd4; border-radius: 4px; padding: 0 6px; font-size: 11px; color: #4e5969; }"
               ".mid { color: #86909c; font-size: 11px; font-family: monospace; }"
               ".meta { width: 100%; border-collapse: collapse; }"
               ".meta td { padding: 3px 0; }"
               ".meta td.lbl { color: #86909c; width: 110px; }"
               "@media print { body { margin: 12mm; } }"
               "</style></head><body>"
               "<h1>%1</h1>"
               "<div class=\"sub\">实验序列配置单 · 共 %2 个步骤 · 导出时间 %3</div>"
               "<table class=\"meta\"><tbody>"
               "<tr><td class=\"lbl\">序列名称</td><td>%1</td></tr>"
               "<tr><td class=\"lbl\">分配通道</td><td>通道 %4</td></tr>"
               "<tr><td class=\"lbl\">创建日期</td><td>%5</td></tr>"
               "<tr><td class=\"lbl\">锁定状态</td><td>%6</td></tr>"
               "</tbody></table>"
               "<h2>序列参数设置</h2>"
               "<table class=\"tbl\"><tbody>%7</tbody></table>"
               "<h2>实验步骤（%2）</h2>%8"
               "</body></html>")
        .arg(escapeHtml(name))
        .arg(steps.size())
        .arg(escapeHtml(dateStr))
        .arg(channelId + 1)
        .arg(escapeHtml(seq.value(QStringLiteral("createdAt")).toString()))
        .arg(seq.value(QStringLiteral("isLocked")).toBool() ? QStringLiteral("已锁定") : QStringLiteral("未锁定"))
        .arg(paramRows)
        .arg(stepBlocks.isEmpty() ? QStringLiteral("<div class=\"sub\">（暂无步骤）</div>") : stepBlocks);
}

} // namespace

QString ExperimentSequenceStore::importSequenceFromFile(const QString &path)
{
    if (path.trimmed().isEmpty())
        return QStringLiteral("未选择文件");

    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return QStringLiteral("无法打开文件：%1").arg(path);

    QJsonParseError parseError;
    const auto doc = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !doc.isObject())
        return QStringLiteral("导入失败：无法解析 .lps 文件，请确认文件格式正确。");

    const auto rootObj = doc.object();
    const auto src = rootObj.value(QStringLiteral("sequence")).isObject()
                         ? rootObj.value(QStringLiteral("sequence")).toObject().toVariantMap()
                         : rootObj.toVariantMap();

    if (!src.contains(QStringLiteral("name")) || !src.value(QStringLiteral("steps")).canConvert<QVariantList>())
        return QStringLiteral("导入失败：无法解析 .lps 文件，请确认文件格式正确。");

    auto &list = m_channelSequences[m_activeChannel];
    if (list.size() >= maxSequencesPerChannel())
        return QStringLiteral("每个通道最多支持 %1 个序列").arg(maxSequencesPerChannel());

    const QString name = uniqueSequenceName(list, src.value(QStringLiteral("name")).toString());
    const auto imported = sanitizeImportedSequence(src, m_activeChannel, name);
    list.append(imported);
    m_selectedSequenceIds.insert(m_activeChannel, imported.value(QStringLiteral("id")).toString());
    persist();
    notifyChannelAndSelection();
    return {};
}

QString ExperimentSequenceStore::exportSelectedSequenceToFile(const QString &filePath)
{
    const auto seq = selectedSequence();
    if (seq.isEmpty())
        return QStringLiteral("请先选择一个序列");

    QString path = filePath.trimmed();
    if (path.isEmpty())
        return QStringLiteral("文件名不能为空");

    if (!path.contains(QLatin1Char('/')) && !path.contains(QLatin1Char('\\'))) {
        const QString dir = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation)
                              + QStringLiteral("/ExperimentSequences");
        QDir().mkpath(dir);
        path = dir + QLatin1Char('/') + path;
    }
    if (!path.endsWith(QStringLiteral(".lps"), Qt::CaseInsensitive))
        path += QStringLiteral(".lps");

    auto exportSeq = seq;
    exportSeq.insert(QStringLiteral("isRunning"), false);
    exportSeq.insert(QStringLiteral("isPaused"), false);
    exportSeq.insert(QStringLiteral("isError"), false);
    exportSeq.insert(QStringLiteral("errorMsg"), QString());

    QJsonObject payload;
    payload.insert(QStringLiteral("format"), QStringLiteral("LPS"));
    payload.insert(QStringLiteral("version"), QStringLiteral("1.0"));
    payload.insert(QStringLiteral("app"), QStringLiteral("电化学工作站上位机"));
    payload.insert(QStringLiteral("exportedAt"), QDateTime::currentDateTimeUtc().toString(Qt::ISODate));
    payload.insert(QStringLiteral("sequence"), QJsonObject::fromVariantMap(exportSeq));

    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text))
        return QStringLiteral("无法写入文件：%1").arg(path);

    file.write(QJsonDocument(payload).toJson(QJsonDocument::Indented));
    return {};
}

QString ExperimentSequenceStore::printSelectedSequence()
{
    const auto seq = selectedSequence();
    if (seq.isEmpty())
        return QStringLiteral("请先选择一个序列");

    QString html = buildPrintHtml(seq);
    const QString printScript = QStringLiteral(
        "<script>window.addEventListener('load',function(){window.print();});</script>");
    if (html.contains(QStringLiteral("</body>")))
        html.replace(QStringLiteral("</body>"), printScript + QStringLiteral("</body>"));
    else
        html += printScript;

    QString safeName = seq.value(QStringLiteral("name")).toString().trimmed();
    safeName.replace(QRegularExpression(QStringLiteral(R"([\\/:*?"<>|])")), QStringLiteral("_"));
    if (safeName.isEmpty())
        safeName = QStringLiteral("sequence");

    const QString path = QStandardPaths::writableLocation(QStandardPaths::TempLocation)
                         + QLatin1Char('/')
                         + safeName
                         + QStringLiteral("_")
                         + QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd_HHmmss"))
                         + QStringLiteral(".html");

    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text))
        return QStringLiteral("无法创建打印文件：%1").arg(path);

    file.write(html.toUtf8());
    file.close();

    if (!QDesktopServices::openUrl(QUrl::fromLocalFile(path)))
        return QStringLiteral("无法打开系统浏览器进行打印，请手动打开：%1").arg(path);

    return {};
}

} // namespace Ms
