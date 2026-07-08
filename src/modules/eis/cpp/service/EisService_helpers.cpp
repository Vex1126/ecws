#include "EisServiceInternal.h"

#include "EisCircuitGraphCore.h"
#include "EisEngine.h"

#include <QCoreApplication>

#include <cmath>
#include <cstring>

namespace Ms {
namespace EisServiceDetail {

bool applicationHasGui()
{
    const QCoreApplication *app = QCoreApplication::instance();
    if (!app)
        return false;
    return std::strcmp(app->metaObject()->className(), "QGuiApplication") == 0;
}

bool autotestUseRealCircuitParser()
{
    return qEnvironmentVariableIntValue("EC_EIS_AUTOTEST_REAL_CIRCUIT") != 0;
}

QVariantMap autotestStubCircuitLayout()
{
    QVariantMap layout;
    QVariantList nodes;
    const auto addNode = [&nodes](int id, const char *label, qreal x, qreal y) {
        QVariantMap n;
        n.insert(QStringLiteral("id"), id);
        n.insert(QStringLiteral("label"), QString::fromLatin1(label));
        n.insert(QStringLiteral("x"), x);
        n.insert(QStringLiteral("y"), y);
        nodes.append(n);
    };
    addNode(1, "WE", 24, 24);
    addNode(2, "R", 112, 24);
    addNode(3, "RQ", 200, 24);
    addNode(4, "RQ", 200, 80);
    addNode(5, "CE+RE", 376, 24);
    layout.insert(QStringLiteral("nodes"), nodes);

    QVariantList edges;
    const auto addEdge = [&edges](int from, int to) {
        QVariantMap e;
        e.insert(QStringLiteral("from"), from);
        e.insert(QStringLiteral("to"), to);
        edges.append(e);
    };
    addEdge(1, 2);
    addEdge(2, 3);
    addEdge(2, 4);
    addEdge(3, 5);
    addEdge(4, 5);
    layout.insert(QStringLiteral("edges"), edges);
    return layout;
}

QVariantMap circuitLayoutFromCdc(const QString &cdc)
{
    QString err;
    return EisCircuitGraphCore::previewLayoutFromCdc(cdc, &err);
}

EisFitJobResult runFitJob(const EisDataSet &dataCopy, const EisFitSettingsDto &fitDto, int numProcs)
{
    QString err;
    QVariantMap fit = EisEngine::fitCircuit(dataCopy, fitDto, numProcs, &err);
    EisFitJobResult out;
    out.error = err;
    out.fitRows = fit.take(QStringLiteral("rows")).toList();
    out.fitMarkerRows = fit.take(QStringLiteral("marker_rows")).toList();
    out.fit = fit;
    if (!out.fit.isEmpty()) {
        // Circuit preview topology uses basic settings CDC (DearEIS: parse_cdc(fit.settings.cdc)),
        // not extended_cdc with fitted parameter annotations — those break graph layout.
        const QVariantMap fitSettings = out.fit.value(QStringLiteral("settings")).toMap();
        QString cdc = fitSettings.value(QStringLiteral("cdc")).toString().trimmed();
        if (cdc.isEmpty())
            cdc = fitDto.cdc.trimmed();
        out.previewCdc = cdc;
    }
    return out;
}

QVariantMap fitMapForProject(const EisFitJobResult &result, const EisDataSet *sourceData)
{
    QVariantMap full = result.fit;
    if (!result.fitRows.isEmpty())
        full.insert(QStringLiteral("rows"), result.fitRows);
    if (!result.fitMarkerRows.isEmpty())
        full.insert(QStringLiteral("marker_rows"), result.fitMarkerRows);
    if (sourceData) {
        full.insert(QStringLiteral("mask"), maskMapFromDataSet(*sourceData));
        full.insert(QStringLiteral("source_point_count"), sourceData->frequencies.size());
    }
    return full;
}

QVariantMap maskMapFromDataSet(const EisDataSet &ds)
{
    QVariantMap maskObj;
    for (auto it = ds.mask.constBegin(); it != ds.mask.constEnd(); ++it) {
        if (it.value())
            maskObj.insert(QString::number(it.key()), true);
    }
    return maskObj;
}

QString fitValidityWarning(const EisProject &project, const QString &dataUuid, const QString &fitUuid)
{
    if (dataUuid.isEmpty() || fitUuid.isEmpty())
        return {};
    const EisDataSet *ds = project.dataSetByUuid(dataUuid);
    if (!ds)
        return QStringLiteral("Data set not found");

    QVariantMap fit;
    for (const QVariant &v : project.fitResults(dataUuid)) {
        const QVariantMap candidate = v.toMap();
        if (candidate.value(QStringLiteral("uuid")).toString() == fitUuid) {
            fit = candidate;
            break;
        }
    }
    if (fit.isEmpty())
        return QStringLiteral("Fit result not found");

    const int fitFreqCount = fit.value(QStringLiteral("frequencies")).toList().size();
    const int unmaskedNow = ds->pointCount(true);
    if (fitFreqCount > 0 && fitFreqCount != unmaskedNow)
        return QStringLiteral("拟合结果与当前数据集的未掩码点数不一致（拟合时 %1 点，当前 %2 点）。")
            .arg(fitFreqCount)
            .arg(unmaskedNow);

    const QVariantMap fitMask = fit.value(QStringLiteral("mask")).toMap();
    if (!fitMask.isEmpty()) {
        int maskedFit = 0;
        for (auto it = fitMask.constBegin(); it != fitMask.constEnd(); ++it) {
            if (it.value().toBool())
                ++maskedFit;
        }
        int maskedNow = 0;
        for (auto it = ds->mask.constBegin(); it != ds->mask.constEnd(); ++it) {
            if (it.value())
                ++maskedNow;
        }
        if (maskedFit != maskedNow)
            return QStringLiteral("拟合时的 Mask 与当前数据集 Mask 数量不同。");

        for (auto it = fitMask.constBegin(); it != fitMask.constEnd(); ++it) {
            bool ok = false;
            const int idx = it.key().toInt(&ok);
            if (!ok || !it.value().toBool())
                continue;
            if (!ds->mask.value(idx, false))
                return QStringLiteral("索引 %1 处的 Mask 与拟合时不一致。").arg(idx + 1);
        }
    }

    const int storedCount = fit.value(QStringLiteral("source_point_count")).toInt();
    if (storedCount > 0 && storedCount != ds->frequencies.size())
        return QStringLiteral("数据集频率点数量已变化（拟合时 %1 点，当前 %2 点）。")
            .arg(storedCount)
            .arg(ds->frequencies.size());

    return {};
}

QVariantList parameterRowsFromFitMap(const QVariantMap &fit)
{
    QVariantList rows;
    const QVariantMap params = fit.value(QStringLiteral("parameters")).toMap();
    const auto elemKeys = params.keys();
    for (const QString &elem : elemKeys) {
        const QVariantMap elemMap = params.value(elem).toMap();
        const auto symKeys = elemMap.keys();
        for (const QString &sym : symKeys) {
            const QVariantMap p = elemMap.value(sym).toMap();
            const double val = p.value(QStringLiteral("value")).toDouble();
            const double stdErr = p.value(QStringLiteral("stderr")).toDouble();
            const bool fixed = p.value(QStringLiteral("fixed")).toBool();
            const bool limited = p.value(QStringLiteral("limited")).toBool();
            QString errPct = QStringLiteral("-");
            if (stdErr != 0.0 && val != 0.0)
                errPct = QString::number(std::abs(stdErr / val) * 100.0, 'f', 2);

            QVariantMap row;
            row.insert(QStringLiteral("element"), elem);
            row.insert(QStringLiteral("parameter"), sym);
            row.insert(QStringLiteral("value"), QString::number(val, 'g', 8));
            row.insert(QStringLiteral("error"), errPct);
            row.insert(QStringLiteral("stderr"), stdErr != 0.0 ? QString::number(stdErr, 'g', 4) : QStringLiteral("-"));
            row.insert(QStringLiteral("fixed"), fixed);
            row.insert(QStringLiteral("limited"), limited);
            row.insert(QStringLiteral("unit"), p.value(QStringLiteral("unit")).toString());
            rows.append(row);
        }
    }
    return rows;
}

QString uniqueDataSetLabel(QString label, const QVector<EisDataSet> &existing)
{
    label = label.trimmed();
    if (label.isEmpty())
        label = QStringLiteral("Data set");

    QString candidate = label;
    int suffix = 0;
    auto labelExists = [&](const QString &probe) {
        for (const EisDataSet &ds : existing) {
            if (ds.label == probe)
                return true;
        }
        return false;
    };

    while (labelExists(candidate)) {
        ++suffix;
        candidate = QStringLiteral("%1 (%2)").arg(label).arg(suffix);
    }
    return candidate;
}

} // namespace EisServiceDetail
} // namespace Ms
