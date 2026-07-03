#include "EisService.h"
#include "EisServiceInternal.h"

#include "EisEngine.h"

#include <QtConcurrent/QtConcurrentRun>

using namespace Ms::EisServiceDetail;


namespace Ms {

QVariantList EisService::parseDataFiles(const QStringList &paths)
{
    QString err;
    const QVector<EisDataSet> sets = EisEngine::parseDataFiles(paths, &err);
    if (!err.isEmpty())
        setLastError(err);
    QVariantList out;
    for (const EisDataSet &ds : sets) {
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), ds.uuid);
        m.insert(QStringLiteral("label"), ds.label);
        m.insert(QStringLiteral("path"), ds.path);
        m.insert(QStringLiteral("pointCount"), ds.pointCount(true));
        out.append(m);
    }
    return out;
}

bool EisService::isLoadDataSetFilesRunning() const
{
    return m_loadDataWatcher.isRunning();
}

bool EisService::isBackgroundTaskRunning() const
{
    return isPerformFitRunning() || isPerformSimulationRunning() || isLoadDataSetFilesRunning();
}

void EisService::applyLoadDataSetFilesResult(const EisLoadDataJobResult &result)
{
    if (!result.success()) {
        const QString message = result.error.isEmpty()
                                    ? QStringLiteral("No data could be parsed from the selected file(s)")
                                    : result.error;
        setLastError(message);
        emit errorOccurred(message);
        return;
    }

    QString lastUuid;
    for (const EisDataSet &parsedSet : result.parsed) {
        EisDataSet ds = parsedSet;
        ds.label = uniqueDataSetLabel(ds.label, m_project.dataSets());
        m_project.addDataSet(ds);
        lastUuid = ds.uuid;
    }

    emit dataSetsChanged();
    if (!lastUuid.isEmpty())
        setActiveDataSetUuid(lastUuid);

    if (!result.error.isEmpty()) {
        setLastError(result.error);
        emit errorOccurred(result.error);
    } else {
        setLastError({});
    }
    emit dataSetsLoaded();
}

bool EisService::loadDataSetFiles(const QStringList &paths)
{
    if (paths.isEmpty())
        return false;
    if (isBackgroundTaskRunning()) {
        setLastError(QStringLiteral("A background task is already in progress"));
        return false;
    }
    if (m_busy) {
        setLastError(QStringLiteral("Application is busy"));
        return false;
    }

    setBusy(true);
    setLastError({});

    const QFuture<EisLoadDataJobResult> future = QtConcurrent::run([paths]() -> EisLoadDataJobResult {
        QString err;
        const QVector<EisDataSet> parsed = EisEngine::parseDataFiles(paths, &err);
        return EisLoadDataJobResult{parsed, err};
    });
    m_loadDataWatcher.setFuture(future);
    return true;
}

void EisService::onLoadDataSetFilesFinished()
{
    setBusy(false);
    const EisLoadDataJobResult result = m_loadDataWatcher.result();
    applyLoadDataSetFilesResult(result);
}

bool EisService::deleteDataSet(const QString &uuid)
{
    if (!m_project.deleteDataSet(uuid))
        return false;
    if (m_activeDataSetUuid == uuid) {
        m_activeDataSetUuid.clear();
        m_spectrumRows.clear();
        emit activeDataSetChanged();
        emit spectrumRowsChanged();
    }
    emit dataSetsChanged();
    emit fitsChanged();
    return true;
}

void EisService::selectDataSet(const QString &uuid) { setActiveDataSetUuid(uuid); }

bool EisService::renameDataSet(const QString &uuid, const QString &label)
{
    const bool ok = m_project.editDataSetLabel(uuid, label);
    if (ok)
        emit dataSetsChanged();
    return ok;
}

bool EisService::toggleDataPoint(int index, bool hidden)
{
    if (m_activeDataSetUuid.isEmpty())
        return false;
    const bool ok = m_project.toggleDataPoint(m_activeDataSetUuid, index, hidden);
    if (ok) {
        refreshSpectrumRows();
        emit spectrumRowsChanged();
    }
    return ok;
}

bool EisService::applyDataSetMask(const QVariantMap &maskByIndex)
{
    if (m_activeDataSetUuid.isEmpty())
        return false;
    QHash<int, bool> mask;
    for (auto it = maskByIndex.constBegin(); it != maskByIndex.constEnd(); ++it) {
        bool ok = false;
        const int idx = it.key().toInt(&ok);
        if (ok && it.value().toBool())
            mask.insert(idx, true);
    }
    const bool ok = m_project.setDataSetMask(m_activeDataSetUuid, mask);
    if (ok) {
        refreshSpectrumRows();
        emit spectrumRowsChanged();
    }
    return ok;
}

QVariantList EisService::spectrumRowsForDataSet(const QString &uuid) const
{
    const EisDataSet *ds = m_project.dataSetByUuid(uuid);
    return ds ? rowsFromDataSet(*ds) : QVariantList{};
}

QVariantList EisService::spectrumRowsForSimulation(const QString &simulationUuid) const
{
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() != simulationUuid)
            continue;

        const EisSimulationPlotRows plotRows = EisEngine::computeSimulationPlotRows(sim);
        if (plotRows.ok && !plotRows.lineRows.isEmpty())
            return plotRows.lineRows;

        const QVariantList stored = sim.value(QStringLiteral("rows")).toList();
        if (!stored.isEmpty())
            return stored;
        return sim.value(QStringLiteral("marker_rows")).toList();
    }
    return {};
}

QVariantList EisService::spectrumMarkerRowsForSimulation(const QString &simulationUuid) const
{
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() != simulationUuid)
            continue;

        const EisSimulationPlotRows plotRows = EisEngine::computeSimulationPlotRows(sim);
        if (plotRows.ok && !plotRows.markerRows.isEmpty())
            return plotRows.markerRows;

        const QVariantList stored = sim.value(QStringLiteral("marker_rows")).toList();
        if (!stored.isEmpty())
            return stored;
        return sim.value(QStringLiteral("rows")).toList();
    }
    return {};
}

QVariantList EisService::spectrumRowsForFit(const QString &dataUuid, const QString &fitUuid) const
{
    for (const QVariant &v : m_project.fitResults(dataUuid)) {
        const QVariantMap fit = v.toMap();
        if (fit.value(QStringLiteral("uuid")).toString() == fitUuid)
            return fit.value(QStringLiteral("rows")).toList();
    }
    return {};
}

QVariantList EisService::spectrumMarkerRowsForFit(const QString &dataUuid,
                                                  const QString &fitUuid) const
{
    for (const QVariant &v : m_project.fitResults(dataUuid)) {
        const QVariantMap fit = v.toMap();
        if (fit.value(QStringLiteral("uuid")).toString() == fitUuid)
            return fit.value(QStringLiteral("marker_rows")).toList();
    }
    return {};
}

} // namespace Ms
