#include "EisService.h"
#include "EisServiceInternal.h"

#include "EisDataSetProcessor.h"

#include <QDateTime>
#include <QGuiApplication>
#include <QClipboard>

namespace Ms {

namespace {

QHash<int, bool> maskFromVariantMap(const QVariantMap &maskByIndex)
{
    QHash<int, bool> mask;
    for (auto it = maskByIndex.constBegin(); it != maskByIndex.constEnd(); ++it) {
        bool ok = false;
        const int idx = it.key().toInt(&ok);
        if (ok && it.value().toBool())
            mask.insert(idx, true);
    }
    return mask;
}

QVariantMap maskToVariantMap(const QHash<int, bool> &mask)
{
    QVariantMap out;
    for (auto it = mask.constBegin(); it != mask.constEnd(); ++it) {
        if (it.value())
            out.insert(QString::number(it.key()), true);
    }
    return out;
}

EisDataSetProcessor::ImpedanceSpec specFromMap(const QVariantMap &map)
{
    EisDataSetProcessor::ImpedanceSpec spec;
    const QString mode = map.value(QStringLiteral("mode")).toString();
    if (mode == QLatin1String("circuit"))
        spec.mode = EisDataSetProcessor::ImpedanceMode::Circuit;
    else if (mode == QLatin1String("fit"))
        spec.mode = EisDataSetProcessor::ImpedanceMode::Fit;
    else if (mode == QLatin1String("dataset"))
        spec.mode = EisDataSetProcessor::ImpedanceMode::DataSet;
    else
        spec.mode = EisDataSetProcessor::ImpedanceMode::Constant;

    spec.constantRe = map.value(QStringLiteral("constantRe")).toDouble();
    spec.constantNegIm = map.value(QStringLiteral("constantNegIm")).toDouble();
    spec.cdc = map.value(QStringLiteral("cdc")).toString();
    spec.parameters = map.value(QStringLiteral("parameters")).toList();
    spec.fitResult = map.value(QStringLiteral("fitResult")).toMap();

    const QString refUuid = map.value(QStringLiteral("referenceUuid")).toString();
    if (!refUuid.isEmpty()) {
        // filled by caller with referenceDataSet
        Q_UNUSED(refUuid);
    }
    return spec;
}

EisDataSetProcessor::InterpolateOptions interpolateOptsFromMap(const QVariantMap &map)
{
    EisDataSetProcessor::InterpolateOptions opts;
    opts.numPoints = std::max(2, map.value(QStringLiteral("numPoints"), 5).toInt());
    opts.numIterations = std::max(1, map.value(QStringLiteral("numIterations"), 3).toInt());
    opts.polar = map.value(QStringLiteral("polar"), true).toBool();

    const QVariantList selected = map.value(QStringLiteral("selectedIndices")).toList();
    for (const QVariant &v : selected) {
        bool ok = false;
        const int idx = v.toInt(&ok);
        if (ok)
            opts.replaceWithSmoothed.insert(idx, true);
    }

    const QVariantList overrides = map.value(QStringLiteral("overrides")).toList();
    for (const QVariant &v : overrides) {
        const QVariantMap o = v.toMap();
        bool ok = false;
        const int idx = o.value(QStringLiteral("index")).toInt(&ok);
        if (!ok)
            continue;
        const double re = o.value(QStringLiteral("re")).toDouble();
        const double negIm = o.value(QStringLiteral("negIm")).toDouble();
        opts.manualOverrides.insert(idx, {re, -negIm});
    }
    return opts;
}

} // namespace

bool EisService::dataSetsShareFrequencies(const QStringList &uuids) const
{
    if (uuids.size() < 2)
        return false;
    const EisDataSet *ref = m_project.dataSetByUuid(uuids.first());
    if (!ref)
        return false;
    for (int i = 1; i < uuids.size(); ++i) {
        const EisDataSet *ds = m_project.dataSetByUuid(uuids[i]);
        if (!ds)
            return false;
        if (!EisDataSetProcessor::frequenciesMatch(ref->frequencies, ds->frequencies))
            return false;
    }
    return true;
}

QVariantList EisService::dataSetUuidsCompatibleWith(const QString &targetUuid) const
{
    QVariantList out;
    const EisDataSet *target = m_project.dataSetByUuid(targetUuid);
    if (!target)
        return out;
    for (const EisDataSet &ds : m_project.dataSets()) {
        if (ds.uuid == targetUuid)
            continue;
        if (EisDataSetProcessor::frequenciesMatch(target->frequencies, ds.frequencies)) {
            QVariantMap m;
            m.insert(QStringLiteral("uuid"), ds.uuid);
            m.insert(QStringLiteral("label"), ds.label);
            out.append(m);
        }
    }
    return out;
}

QVariantList EisService::fitResultsForDataSet(const QString &dataUuid) const
{
    QVariantList out;
    for (const QVariant &v : m_project.fitResults(dataUuid)) {
        const QVariantMap fit = v.toMap();
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), fit.value(QStringLiteral("uuid")));
        const QVariantMap settings = fit.value(QStringLiteral("settings")).toMap();
        QString cdc = settings.value(QStringLiteral("basic_cdc")).toString().trimmed();
        if (cdc.isEmpty())
            cdc = settings.value(QStringLiteral("cdc")).toString().trimmed();
        if (cdc.startsWith(QLatin1Char('[')) && cdc.endsWith(QLatin1Char(']')))
            cdc = cdc.mid(1, cdc.size() - 2);
        m.insert(QStringLiteral("cdc"), cdc);
        const qint64 ts = fit.value(QStringLiteral("timestamp")).toLongLong();
        m.insert(QStringLiteral("timestamp"),
                 ts > 0 ? QDateTime::fromSecsSinceEpoch(ts).toString(QStringLiteral("yyyy-MM-dd hh:mm:ss"))
                        : fit.value(QStringLiteral("timestamp")));
        m.insert(QStringLiteral("fit"), fit);
        out.append(m);
    }
    return out;
}

QVariantList EisService::previewAverageDataSets(const QStringList &uuids) const
{
    QVector<EisDataSet> sources;
    for (const QString &id : uuids) {
        if (const EisDataSet *ds = m_project.dataSetByUuid(id))
            sources.append(*ds);
    }
    return EisDataSetProcessor::previewAverageCurve(sources);
}

QVariantList EisService::previewParallelImpedance(const QString &uuid,
                                                  const QVariantMap &options) const
{
    const EisDataSet *src = m_project.dataSetByUuid(uuid);
    if (!src)
        return {};
    auto spec = specFromMap(options);
    if (spec.mode == EisDataSetProcessor::ImpedanceMode::DataSet) {
        const EisDataSet *ref = m_project.dataSetByUuid(options.value(QStringLiteral("referenceUuid")).toString());
        if (!ref)
            return {};
        spec.referenceDataSet = *ref;
    }
    const auto result = EisDataSetProcessor::addParallelImpedance(*src, spec);
    if (!result.ok)
        return {};
    return EisDataSetProcessor::rowsFromDataSet(result.dataSet, true);
}

QVariantList EisService::previewSubtractImpedance(const QString &uuid,
                                                  const QVariantMap &options) const
{
    const EisDataSet *src = m_project.dataSetByUuid(uuid);
    if (!src)
        return {};
    auto spec = specFromMap(options);
    if (spec.mode == EisDataSetProcessor::ImpedanceMode::DataSet) {
        const EisDataSet *ref = m_project.dataSetByUuid(options.value(QStringLiteral("referenceUuid")).toString());
        if (!ref)
            return {};
        spec.referenceDataSet = *ref;
    } else if (spec.mode == EisDataSetProcessor::ImpedanceMode::Fit) {
        spec.fitResult = options.value(QStringLiteral("fitResult")).toMap();
    }
    const auto result = EisDataSetProcessor::subtractImpedance(*src, spec);
    if (!result.ok)
        return {};
    return EisDataSetProcessor::rowsFromDataSet(result.dataSet, true);
}

bool EisService::commitProcessedDataSet(const EisDataSet &ds, bool selectNew)
{
    EisDataSet copy = ds;
    copy.label = EisServiceDetail::uniqueDataSetLabel(copy.label, m_project.dataSets());
    m_project.addDataSet(copy);
    emit dataSetsChanged();
    if (selectNew)
        setActiveDataSetUuid(copy.uuid);
    setLastError({});
    return true;
}

bool EisService::averageDataSets(const QStringList &uuids, const QString &label)
{
    if (uuids.size() < 2) {
        setLastError(QStringLiteral("Select at least two data sets"));
        return false;
    }
    QVector<EisDataSet> sources;
    for (const QString &id : uuids) {
        const EisDataSet *ds = m_project.dataSetByUuid(id);
        if (!ds) {
            setLastError(QStringLiteral("Data set not found"));
            return false;
        }
        sources.append(*ds);
    }
    const auto result = EisDataSetProcessor::average(sources, label);
    if (!result.ok) {
        setLastError(result.error);
        return false;
    }
    return commitProcessedDataSet(result.dataSet, true);
}

bool EisService::copyDataSetMaskFrom(const QString &targetUuid, const QString &sourceUuid)
{
    const EisDataSet *target = m_project.dataSetByUuid(targetUuid);
    const EisDataSet *source = m_project.dataSetByUuid(sourceUuid);
    if (!target || !source) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }
    const auto result = EisDataSetProcessor::copyMask(*target, *source);
    if (!result.ok) {
        setLastError(result.error);
        return false;
    }
    m_project.setDataSetMask(targetUuid, result.dataSet.mask);
    if (targetUuid == m_activeDataSetUuid)
        refreshSpectrumRows();
    emit dataSetsChanged();
    emit spectrumRowsChanged();
    setLastError({});
    return true;
}

bool EisService::applyDataSetMaskForUuid(const QString &uuid, const QVariantMap &maskByIndex)
{
    const bool ok = m_project.setDataSetMask(uuid, maskFromVariantMap(maskByIndex));
    if (!ok) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }
    if (uuid == m_activeDataSetUuid) {
        refreshSpectrumRows();
        emit spectrumRowsChanged();
    }
    emit dataSetsChanged();
    setLastError({});
    return true;
}

bool EisService::toggleDataSetMaskRange(const QString &uuid, int fromIndex, int toIndex,
                                        bool excludeAll, bool includeAll)
{
    const EisDataSet *ds = m_project.dataSetByUuid(uuid);
    if (!ds) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }
    const QHash<int, bool> mask =
        EisDataSetProcessor::toggleMaskRange(*ds, fromIndex, toIndex, excludeAll, includeAll);
    return applyDataSetMaskForUuid(uuid, maskToVariantMap(mask));
}

bool EisService::interpolateDataSet(const QString &uuid, const QVariantMap &options)
{
    const EisDataSet *src = m_project.dataSetByUuid(uuid);
    if (!src) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }
    const auto result = EisDataSetProcessor::interpolate(*src, interpolateOptsFromMap(options));
    if (!result.ok) {
        setLastError(result.error);
        return false;
    }
    return commitProcessedDataSet(result.dataSet, true);
}

bool EisService::addParallelImpedanceToDataSet(const QString &uuid, const QVariantMap &options)
{
    const EisDataSet *src = m_project.dataSetByUuid(uuid);
    if (!src) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }
    auto spec = specFromMap(options);
    if (spec.mode == EisDataSetProcessor::ImpedanceMode::DataSet) {
        const EisDataSet *ref = m_project.dataSetByUuid(options.value(QStringLiteral("referenceUuid")).toString());
        if (!ref) {
            setLastError(QStringLiteral("Reference data set not found"));
            return false;
        }
        spec.referenceDataSet = *ref;
    }
    const auto result = EisDataSetProcessor::addParallelImpedance(*src, spec);
    if (!result.ok) {
        setLastError(result.error);
        return false;
    }
    return commitProcessedDataSet(result.dataSet, true);
}

bool EisService::subtractImpedanceFromDataSet(const QString &uuid, const QVariantMap &options)
{
    const EisDataSet *src = m_project.dataSetByUuid(uuid);
    if (!src) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }
    auto spec = specFromMap(options);
    if (spec.mode == EisDataSetProcessor::ImpedanceMode::DataSet) {
        const EisDataSet *ref = m_project.dataSetByUuid(options.value(QStringLiteral("referenceUuid")).toString());
        if (!ref) {
            setLastError(QStringLiteral("Reference data set not found"));
            return false;
        }
        spec.referenceDataSet = *ref;
    } else if (spec.mode == EisDataSetProcessor::ImpedanceMode::Fit) {
        spec.fitResult = options.value(QStringLiteral("fitResult")).toMap();
    }
    const auto result = EisDataSetProcessor::subtractImpedance(*src, spec);
    if (!result.ok) {
        setLastError(result.error);
        return false;
    }
    return commitProcessedDataSet(result.dataSet, true);
}

QVariantList EisService::spectrumRowsForDataSetUuid(const QString &uuid) const
{
    return spectrumRowsForDataSet(uuid);
}

} // namespace Ms
