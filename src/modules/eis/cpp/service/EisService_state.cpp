#include "EisService.h"

#include "EisTypes.h"



namespace Ms {

void EisService::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

void EisService::setLastError(const QString &message)
{
    if (m_lastError == message)
        return;
    m_lastError = message;
    emit lastErrorChanged();
}

void EisService::refreshSpectrumRows()
{
    const EisDataSet *ds = m_project.dataSetByUuid(m_activeDataSetUuid);
    m_spectrumRows = ds ? rowsFromDataSet(*ds) : QVariantList{};
}

QVariantList EisService::rowsFromDataSet(const EisDataSet &ds)
{
    QVariantList rows;
    for (int i = 0; i < ds.frequencies.size(); ++i) {
        const bool hidden = ds.mask.value(i, false);
        rows.append(spectrumRowToVariantMap(i, ds.frequencies[i], ds.realImpedances[i],
                                            ds.imagImpedances[i], hidden));
    }
    return rows;
}

EisFitSettingsDto EisService::fitSettingsFromMap(const QVariantMap &map)
{
    EisFitSettingsDto s;
    s.cdc = map.value(QStringLiteral("cdc")).toString();
    s.method = cnlsMethodFromString(map.value(QStringLiteral("method")).toString());
    s.weight = fitWeightFromString(map.value(QStringLiteral("weight")).toString());
    s.maxNfev = map.value(QStringLiteral("max_nfev"), 1000).toInt();
    s.timeoutSec = map.value(QStringLiteral("timeout"), 0).toInt();
    return s;
}

EisSimulationSettingsDto EisService::simulationSettingsFromMap(const QVariantMap &map)
{
    EisSimulationSettingsDto s;
    s.cdc = map.value(QStringLiteral("cdc")).toString();
    s.minFrequencyHz = map.value(QStringLiteral("min_frequency"), 0.01).toDouble();
    s.maxFrequencyHz = map.value(QStringLiteral("max_frequency"), 10000.0).toDouble();
    s.numPerDecade = map.value(QStringLiteral("num_per_decade"), 10).toInt();
    return s;
}

} // namespace Ms
