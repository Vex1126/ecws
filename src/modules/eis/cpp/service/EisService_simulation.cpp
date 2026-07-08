#include "EisService.h"

#include "EisEngine.h"

#include <QtConcurrent/QtConcurrentRun>



namespace Ms {

bool EisService::performSimulation(const QVariantMap &settings)
{
    if (isBackgroundTaskRunning()) {
        setLastError(QStringLiteral("A background task is already in progress"));
        return false;
    }
    if (m_busy) {
        setLastError(QStringLiteral("Application is busy"));
        return false;
    }

    const EisSimulationSettingsDto simDto = simulationSettingsFromMap(settings);
    m_pendingSimulationSettings = settings;
    setBusy(true);
    setLastError({});

    const QFuture<EisSimulationJobResult> future = QtConcurrent::run(
        [simDto]() -> EisSimulationJobResult {
            QString err;
            const QVariantMap sim = EisEngine::simulateSpectrum(simDto, &err);
            return EisSimulationJobResult{sim, err};
        });
    m_performSimulationWatcher.setFuture(future);
    return true;
}

void EisService::onPerformSimulationFinished()
{
    setBusy(false);
    const EisSimulationJobResult result = m_performSimulationWatcher.result();
    applyPerformSimulationResult(result);
}

bool EisService::deleteSimulationResult(const QString &simulationUuid)
{
    const bool ok = m_project.deleteSimulation(simulationUuid);
    if (ok) {
        if (m_activeSimulationUuid == simulationUuid)
            m_activeSimulationUuid.clear();
        emit simulationsChanged();
        emit activeSimulationChanged();
    }
    return ok;
}

void EisService::selectSimulationResult(const QString &simulationUuid)
{
    if (m_activeSimulationUuid == simulationUuid)
        return;
    m_activeSimulationUuid = simulationUuid;
    emit activeSimulationChanged();
}

void EisService::applySimulationSettings(const QVariantMap &settings)
{
    m_pendingSimulationSettings = settings;
}

bool EisService::loadSimulationAsDataSet(const QString &simulationUuid, double noisePct)
{
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() != simulationUuid)
            continue;

        QString err;
        const EisDataSet ds = EisEngine::dataSetFromSimulation(sim, noisePct, &err);
        if (!ds.isValid()) {
            setLastError(err.isEmpty() ? QStringLiteral("Could not load simulation as data set")
                                       : err);
            return false;
        }

        m_project.addDataSet(ds);
        emit dataSetsChanged();
        setActiveDataSetUuid(ds.uuid);
        setLastError({});
        return true;
    }

    setLastError(QStringLiteral("Simulation result not found"));
    return false;
}

} // namespace Ms
