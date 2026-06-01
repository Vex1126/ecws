#include "EisService.h"

#include "EisCircuitLayout.h"
#include "EisEngine.h"
#include "EisTypes.h"

#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

EisService::EisService(QObject *parent)
    : QObject(parent)
{
    m_pendingFitSettings = defaultFitSettings();
    m_pendingSimulationSettings = defaultSimulationSettings();
}

EisService *EisService::create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    static EisService instance;
    QQmlEngine::setObjectOwnership(&instance, QQmlEngine::CppOwnership);
    if (qmlEngine)
        qmlEngine->setObjectOwnership(&instance, QQmlEngine::CppOwnership);
    return &instance;
}

QString EisService::projectLabel() const { return m_project.label(); }
QString EisService::projectUuid() const { return m_project.uuid(); }

QString EisService::activeDataSetUuid() const { return m_activeDataSetUuid; }

void EisService::setActiveDataSetUuid(const QString &uuid)
{
    if (m_activeDataSetUuid == uuid)
        return;
    m_activeDataSetUuid = uuid;
    m_activeFitUuid.clear();
    refreshSpectrumRows();
    emit activeDataSetChanged();
    emit spectrumRowsChanged();
    emit fitsChanged();
}

QString EisService::activeFitUuid() const { return m_activeFitUuid; }
QString EisService::activeSimulationUuid() const { return m_activeSimulationUuid; }

QVariantList EisService::dataSetSummaries() const
{
    QVariantList out;
    for (const EisDataSet &ds : m_project.dataSets()) {
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), ds.uuid);
        m.insert(QStringLiteral("name"), ds.label);
        m.insert(QStringLiteral("label"), ds.label);
        m.insert(QStringLiteral("path"), ds.path);
        m.insert(QStringLiteral("pointCount"), ds.pointCount(true));
        out.append(m);
    }
    return out;
}

QVariantList EisService::spectrumRows() const { return m_spectrumRows; }

QVariantList EisService::fitSummaries() const
{
    if (m_activeDataSetUuid.isEmpty())
        return {};
    QVariantList out;
    for (const QVariant &v : m_project.fitResults(m_activeDataSetUuid)) {
        const QVariantMap fit = v.toMap();
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), fit.value(QStringLiteral("uuid")));
        m.insert(QStringLiteral("cdc"), fit.value(QStringLiteral("cdc")));
        m.insert(QStringLiteral("pseudo_chisqr"), fit.value(QStringLiteral("pseudo_chisqr")));
        m.insert(QStringLiteral("timestamp"), fit.value(QStringLiteral("timestamp")));
        out.append(m);
    }
    return out;
}

QVariantList EisService::simulationSummaries() const
{
    QVariantList out;
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), sim.value(QStringLiteral("uuid")));
        m.insert(QStringLiteral("cdc"), sim.value(QStringLiteral("cdc")));
        m.insert(QStringLiteral("timestamp"), sim.value(QStringLiteral("timestamp")));
        out.append(m);
    }
    return out;
}

QVariantMap EisService::activeFitResult() const
{
    if (m_activeDataSetUuid.isEmpty() || m_activeFitUuid.isEmpty())
        return {};
    for (const QVariant &v : m_project.fitResults(m_activeDataSetUuid)) {
        const QVariantMap fit = v.toMap();
        if (fit.value(QStringLiteral("uuid")).toString() == m_activeFitUuid)
            return fit;
    }
    return {};
}

QVariantMap EisService::activeSimulationResult() const
{
    if (m_activeSimulationUuid.isEmpty())
        return {};
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() == m_activeSimulationUuid)
            return sim;
    }
    return {};
}

QStringList EisService::cnlsMethodLabels() const { return Ms::cnlsMethodLabels(); }
QStringList EisService::fitWeightLabels() const { return Ms::fitWeightLabels(); }

QVariantMap EisService::defaultFitSettings() const
{
    QVariantMap m;
    m.insert(QStringLiteral("cdc"), QStringLiteral("R(RQ)(RQ)"));
    m.insert(QStringLiteral("method"), QStringLiteral("auto"));
    m.insert(QStringLiteral("weight"), QStringLiteral("auto"));
    m.insert(QStringLiteral("max_nfev"), 1000);
    m.insert(QStringLiteral("timeout"), 0);
    return m;
}

QVariantMap EisService::defaultSimulationSettings() const
{
    QVariantMap m;
    m.insert(QStringLiteral("cdc"), QStringLiteral("R(RQ)(RQ)"));
    m.insert(QStringLiteral("min_frequency"), 0.01);
    m.insert(QStringLiteral("max_frequency"), 10000.0);
    m.insert(QStringLiteral("num_per_decade"), 10);
    return m;
}

void EisService::initDemoDataSet()
{
    if (!m_project.dataSets().isEmpty())
        return;
    static const double freqs[] = {
        10000, 7943.3, 6309.6, 5011.9, 3981.1, 3162.3, 2511.9, 1995.3, 1584.9, 1258.9,
        1000, 794.33, 630.96, 501.19, 398.11, 316.23, 251.19, 199.53, 158.49, 125.89,
        100, 79.433, 63.096, 50.119, 39.811, 31.623, 25.119, 19.953, 15.849, 12.589};
    static const double re[] = {
        103.1, 102.8, 102.2, 101.4, 100.3, 98.9, 97.1, 94.9, 92.2, 88.9,
        85.0, 80.4, 75.1, 69.0, 62.0, 54.0, 45.0, 35.0, 24.0, 12.0,
        -1.0, -15.0, -30.0, -47.0, -65.0, -85.0, -106.0, -128.0, -151.0, -175.0};
    static const double im[] = {
        -11.2, -12.5, -14.1, -16.2, -18.8, -22.1, -26.0, -30.8, -36.5, -43.2,
        -51.0, -59.8, -70.2, -82.5, -97.0, -114.0, -134.0, -158.0, -186.0, -220.0,
        -260.0, -305.0, -355.0, -410.0, -470.0, -535.0, -605.0, -680.0, -760.0, -845.0};
    QVector<double> f, zr, zi;
    for (int i = 0; i < 30; ++i) {
        f.append(freqs[i]);
        zr.append(re[i]);
        zi.append(im[i]);
    }
    EisDataSet ds = EisDataSet::fromSpectrumArrays(f, zr, zi, QStringLiteral("Test"));
    m_project.addDataSet(ds);
    setActiveDataSetUuid(ds.uuid);
    emit dataSetsChanged();
}

void EisService::newProject()
{
    m_project = EisProject();
    m_activeDataSetUuid.clear();
    m_activeFitUuid.clear();
    m_activeSimulationUuid.clear();
    m_spectrumRows.clear();
    setLastError({});
    emit projectChanged();
    emit dataSetsChanged();
    emit activeDataSetChanged();
    emit spectrumRowsChanged();
    emit fitsChanged();
    emit simulationsChanged();
}

bool EisService::loadProject(const QString &path)
{
    setBusy(true);
    QString err;
    const bool ok = m_project.loadFromFile(path, &err);
    setBusy(false);
    if (!ok) {
        setLastError(err);
        emit errorOccurred(err);
        return false;
    }
    setLastError({});
    if (!m_project.dataSets().isEmpty())
        setActiveDataSetUuid(m_project.dataSets().first().uuid);
    emit projectChanged();
    emit dataSetsChanged();
    emit simulationsChanged();
    return true;
}

bool EisService::saveProject(const QString &path)
{
    QString err;
    const bool ok = m_project.saveToFile(path, &err);
    if (!ok) {
        setLastError(err);
        emit errorOccurred(err);
    }
    return ok;
}

bool EisService::validateCdc(const QString &cdc)
{
    QString err;
    const bool ok = EisEngine::validateCdc(cdc, &err);
    if (!ok)
        setLastError(err);
    return ok;
}

QVariantMap EisService::circuitPreviewFromCdc(const QString &cdc) const
{
    QString err;
    const EisCircuitGraph graph = EisCircuitGraph::fromCdc(cdc, &err);
    Q_UNUSED(err)
    return graph.toVariantMap();
}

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

namespace {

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

} // namespace

bool EisService::loadDataSetFiles(const QStringList &paths)
{
    if (paths.isEmpty())
        return false;

    setBusy(true);
    QString err;
    const QVector<EisDataSet> parsed = EisEngine::parseDataFiles(paths, &err);
    setBusy(false);

    if (parsed.isEmpty()) {
        const QString message = err.isEmpty()
                                    ? QStringLiteral("No data could be parsed from the selected file(s)")
                                    : err;
        setLastError(message);
        emit errorOccurred(message);
        return false;
    }

    QString lastUuid;
    for (const EisDataSet &parsedSet : parsed) {
        EisDataSet ds = parsedSet;
        ds.label = uniqueDataSetLabel(ds.label, m_project.dataSets());
        m_project.addDataSet(ds);
        lastUuid = ds.uuid;
    }

    emit dataSetsChanged();
    if (!lastUuid.isEmpty())
        setActiveDataSetUuid(lastUuid);

    if (!err.isEmpty()) {
        setLastError(err);
        emit errorOccurred(err);
    } else {
        setLastError({});
    }
    return true;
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
        if (sim.value(QStringLiteral("uuid")).toString() == simulationUuid)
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

bool EisService::performFit(const QVariantMap &settings, int numProcs)
{
    if (m_activeDataSetUuid.isEmpty()) {
        setLastError(QStringLiteral("No active data set"));
        return false;
    }
    const EisDataSet *ds = m_project.dataSetByUuid(m_activeDataSetUuid);
    if (!ds) {
        setLastError(QStringLiteral("Data set not found"));
        return false;
    }

    setBusy(true);
    QString err;
    const QVariantMap fit = EisEngine::fitCircuit(*ds, fitSettingsFromMap(settings), numProcs, &err);
    setBusy(false);
    if (fit.isEmpty()) {
        setLastError(err);
        emit errorOccurred(err);
        return false;
    }
    m_project.addFit(m_activeDataSetUuid, fit);
    m_activeFitUuid = fit.value(QStringLiteral("uuid")).toString();
    emit fitsChanged();
    emit activeFitChanged();
    emit fitFinished(fit);
    setLastError({});
    return true;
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

bool EisService::performSimulation(const QVariantMap &settings)
{
    setBusy(true);
    QString err;
    const QVariantMap sim = EisEngine::simulateSpectrum(simulationSettingsFromMap(settings), &err);
    setBusy(false);
    if (sim.isEmpty()) {
        setLastError(err);
        emit errorOccurred(err);
        return false;
    }
    m_project.addSimulation(sim);
    m_activeSimulationUuid = sim.value(QStringLiteral("uuid")).toString();
    emit simulationsChanged();
    emit activeSimulationChanged();
    emit simulationFinished(sim);
    setLastError({});
    return true;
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
    Q_UNUSED(noisePct)
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() != simulationUuid)
            continue;
        const QVariantList fList = sim.value(QStringLiteral("frequencies")).toList();
        const QVariantList reList = sim.value(QStringLiteral("real_impedances")).toList();
        const QVariantList imList = sim.value(QStringLiteral("imaginary_impedances")).toList();
        QVector<double> f, re, im;
        for (const QVariant &x : fList)
            f.append(x.toDouble());
        for (const QVariant &x : reList)
            re.append(x.toDouble());
        for (const QVariant &x : imList)
            im.append(x.toDouble());
        EisDataSet ds = EisDataSet::fromSpectrumArrays(f, re, im,
                                                     QStringLiteral("Simulation %1").arg(simulationUuid.left(8)));
        m_project.addDataSet(ds);
        emit dataSetsChanged();
        setActiveDataSetUuid(ds.uuid);
        return true;
    }
    return false;
}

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
