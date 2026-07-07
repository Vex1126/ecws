#include "EisService.h"
#include "EisServiceInternal.h"

#include <QTimer>

using namespace Ms::EisServiceDetail;


namespace Ms {

bool EisService::isPerformFitRunning() const
{
    return m_performFitJobActive;
}

bool EisService::isPerformSimulationRunning() const
{
    return m_performSimulationWatcher.isRunning();
}

void EisService::applyPerformSimulationResult(const EisSimulationJobResult &result)
{
    if (!result.success()) {
        setLastError(result.error);
        emit errorOccurred(result.error);
        return;
    }

    m_project.addSimulation(result.simulation);
    setLastError({});
    m_activeSimulationUuid = result.simulation.value(QStringLiteral("uuid")).toString();

    emit simulationsChanged();
    emit activeSimulationChanged();
    emit simulationFinished(result.simulation);
}

void EisService::applyPerformFitResult(const QString &dataSetUuid, const EisFitJobResult &result)
{
    if (!result.success()) {
        setLastError(result.error);
        emit errorOccurred(result.error);
        return;
    }

    m_project.addFit(dataSetUuid, fitMapForProject(result));
    setLastError({});

    const QString newFitUuid = result.fit.value(QStringLiteral("uuid")).toString();
    const bool selectOnActiveDataSet = (m_activeDataSetUuid == dataSetUuid);
    if (selectOnActiveDataSet)
        m_activeFitUuid = newFitUuid;

    m_circuitPreviewCdc = result.previewCdc;
    if (!result.circuitPreviewLayout.isEmpty()) {
        m_circuitPreviewLayout = result.circuitPreviewLayout;
    } else {
        m_circuitPreviewLayout.clear();
    }

    // DearEIS select_fit_result: defer fitFinished + async circuit layout (no fromCdc on GUI thread).
    const int deferMs = autotestMode() ? 400 : 200;
    const int layoutMs = autotestMode() ? 600 : 200;
    if (applicationHasGui() && !m_circuitPreviewCdc.isEmpty()) {
        QTimer::singleShot(layoutMs, this, [this]() {
            scheduleCircuitPreviewLayout(m_circuitPreviewCdc);
        });
    }
    QTimer::singleShot(deferMs, this, [this]() {
        if (!applicationHasGui() || m_circuitPreviewCdc.isEmpty())
            emit circuitPreviewLayoutChanged();
        qInfo().noquote() << "[eis.service] emit fitFinished (deferred)";
        emit fitFinished();
    });
}

bool EisService::performFit(const QVariantMap &settings, int numProcs)
{
    if (isBackgroundTaskRunning()) {
        setLastError(QStringLiteral("A background task is already in progress"));
        return false;
    }
    if (m_busy) {
        setLastError(QStringLiteral("Application is busy"));
        return false;
    }
    if (m_activeDataSetUuid.isEmpty()) {
        setLastError(QStringLiteral("No active data set"));
        return false;
    }
    const EisDataSet *ds = m_project.dataSetByUuid(m_activeDataSetUuid);
    if (!ds) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }

    m_performFitDataCopy = *ds;
    m_performFitDto = fitSettingsFromMap(settings);
    m_performFitNumProcs = numProcs;
    m_performFitDataSetUuid = m_activeDataSetUuid;
    setLastError({});

    // Do NOT setBusy(true) here — busyChanged re-enters the whole EIS QML tree on the same stack.
    // Fitting tab uses localFitBusy; isBackgroundTaskRunning() uses QFutureWatcher only.
    // Queued slots (not QTimer lambdas) keep fit payloads off the primary-host stack.
    QMetaObject::invokeMethod(this, &EisService::startPerformFitJob, Qt::QueuedConnection);
    qInfo().noquote() << "[eis.service] performFit queued dataSet=" << m_performFitDataSetUuid
                      << "cdc=" << m_performFitDto.cdc;
    return true;
}

void EisService::startPerformFitJob()
{
    if (m_performFitJobActive) {
        qWarning().noquote() << "[eis.service] startPerformFitJob skipped (job active)";
        return;
    }
    m_performFitJobActive = true;

    const QString dataSetUuid = m_performFitDataSetUuid;
    qInfo().noquote() << "[eis.service] performFit started dataSet=" << dataSetUuid
                      << "cdc=" << m_performFitDto.cdc;

    m_pendingFitApplyDataSetUuid = dataSetUuid;
    QMetaObject::invokeMethod(this, &EisService::runPerformFitCompute, Qt::QueuedConnection);
}

void EisService::runPerformFitCompute()
{
    qInfo().noquote() << "[eis.service] performFit compute begin";
    m_pendingFitResult = std::make_unique<EisFitJobResult>(
        runFitJob(m_performFitDataCopy, m_performFitDto, m_performFitNumProcs));
    m_performFitJobActive = false;
    m_performFitDataSetUuid.clear();
    qInfo().noquote() << "[eis.service] performFit compute done success="
                      << (m_pendingFitResult && m_pendingFitResult->success());
    QMetaObject::invokeMethod(this, &EisService::applyPendingPerformFitResult, Qt::QueuedConnection);
}

void EisService::applyPendingPerformFitResult()
{
    if (!m_pendingFitResult) {
        qWarning().noquote() << "[eis.service] performFit apply skipped (no pending result)";
        return;
    }
    const QString dataSetUuid = m_pendingFitApplyDataSetUuid;
    m_pendingFitApplyDataSetUuid.clear();
    if (!m_pendingFitResult->success()) {
        setLastError(m_pendingFitResult->error);
        emit errorOccurred(m_pendingFitResult->error);
        qInfo().noquote() << "[eis.service] performFit failed:" << m_pendingFitResult->error;
        m_pendingFitResult.reset();
        return;
    }
    EisFitJobResult &enriched = *m_pendingFitResult;
    if (enriched.previewCdc.isEmpty()) {
        const QVariantMap fitSettings = enriched.fit.value(QStringLiteral("settings")).toMap();
        enriched.previewCdc = fitSettings.value(QStringLiteral("cdc")).toString().trimmed();
        if (enriched.previewCdc.isEmpty())
            enriched.previewCdc = m_performFitDto.cdc.trimmed();
    }
    qInfo().noquote() << "[eis.service] performFit apply begin";
    applyPerformFitResult(dataSetUuid, enriched);
    m_pendingFitResult.reset();
    qInfo().noquote() << "[eis.service] performFit applied on GUI thread";
}

bool EisService::deleteFitResult(const QString &fitUuid)
{
    if (m_activeDataSetUuid.isEmpty())
        return false;
    const bool ok = m_project.deleteFit(m_activeDataSetUuid, fitUuid);
    if (ok) {
        if (m_activeFitUuid == fitUuid)
            m_activeFitUuid.clear();
        emit fitsChanged();
        emit activeFitChanged();
    }
    return ok;
}

void EisService::selectFitResult(const QString &fitUuid)
{
    if (m_activeFitUuid == fitUuid)
        return;
    m_activeFitUuid = fitUuid;
    emit activeFitChanged();
}

void EisService::applyFitSettings(const QVariantMap &settings)
{
    m_pendingFitSettings = settings;
}

} // namespace Ms
