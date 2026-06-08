#include "EisService.h"

#include "EisCircuitGraphCore.h"
#include "EisCircuitLayout.h"
#include "EisEngine.h"
#include "EisTypes.h"

#include <QQmlEngine>
#include <QJSEngine>
#include <QDebug>
#include <QCoreApplication>
#include <QTimer>
#include <cstring>
#include <QtConcurrent/QtConcurrentRun>
#include <cmath>

namespace Ms {

namespace {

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

/** Minimal graph for EC_EIS_AUTOTEST (fromCdc overflows thin selftest process stack). */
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
    out.fit = fit;
    if (!out.fit.isEmpty()) {
        QString cdc = out.fit.value(QStringLiteral("cdc")).toString();
        if (cdc.isEmpty())
            cdc = fitDto.cdc;
        out.previewCdc = cdc;
        // Layout via requestCircuitPreviewLayout (fromCdc here overflows GUI-thread performFit stack).
    }
    return out;
}

QVariantMap fitMapForProject(const EisFitJobResult &result)
{
    QVariantMap full = result.fit;
    if (!result.fitRows.isEmpty())
        full.insert(QStringLiteral("rows"), result.fitRows);
    return full;
}

} // namespace

EisService::EisService(QObject *parent)
    : QObject(parent)
{
    m_circuitEditor.clear();
    m_pendingFitSettings = defaultFitSettings();
    m_pendingSimulationSettings = defaultSimulationSettings();
    connect(&m_performSimulationWatcher, &QFutureWatcher<EisSimulationJobResult>::finished, this,
            &EisService::onPerformSimulationFinished, Qt::QueuedConnection);
    connect(&m_loadDataWatcher, &QFutureWatcher<EisLoadDataJobResult>::finished, this,
            &EisService::onLoadDataSetFilesFinished);
    connect(&m_circuitPreviewWatcher, &QFutureWatcher<QVariantMap>::finished, this,
            &EisService::onCircuitPreviewLayoutFinished, Qt::QueuedConnection);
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

bool EisService::autotestMode() const
{
    return qEnvironmentVariableIntValue("EC_EIS_AUTOTEST") != 0;
}

bool EisService::integrationTestMode() const
{
    return qEnvironmentVariableIntValue("EC_EIS_INTEGRATION_TEST") != 0;
}

QString EisService::integrationTestCdc() const
{
    const QByteArray env = qgetenv("EC_EIS_INTEGRATION_CDC");
    if (!env.isEmpty())
        return QString::fromUtf8(env);
    return QStringLiteral("[R([RC])]");
}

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

QVariantMap EisService::slimFitMapForQml(const QVariantMap &full)
{
    if (full.isEmpty())
        return {};
    static const char *scalarKeys[] = {
        "uuid",        "timestamp",   "cdc",           "parameters", "settings",
        "statisticsText", "pseudo_chisqr", "chisqr",   "red_chisqr", "aic",
        "bic",         "ndata",       "nfree",         "nfev",       "method",
        "weight",
    };
    QVariantMap slim;
    for (const char *key : scalarKeys) {
        const QString qkey = QString::fromUtf8(key);
        if (full.contains(qkey))
            slim.insert(qkey, full.value(qkey));
    }
    return slim;
}

namespace {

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
            QString err = QStringLiteral("-");
            const double stdErr = p.value(QStringLiteral("stderr")).toDouble();
            if (stdErr != 0.0 && val != 0.0)
                err = QString::number(std::abs(stdErr / val) * 100.0, 'f', 2);

            QVariantMap row;
            row.insert(QStringLiteral("element"), elem);
            row.insert(QStringLiteral("parameter"), sym);
            row.insert(QStringLiteral("value"), val);
            row.insert(QStringLiteral("error"), err);
            rows.append(row);
        }
    }
    return rows;
}

} // namespace

QVariantMap EisService::activeFitResult() const
{
    if (m_activeDataSetUuid.isEmpty() || m_activeFitUuid.isEmpty())
        return {};
    for (const QVariant &v : m_project.fitResults(m_activeDataSetUuid)) {
        const QVariantMap fit = v.toMap();
        if (fit.value(QStringLiteral("uuid")).toString() == m_activeFitUuid)
            return slimFitMapForQml(fit);
    }
    return {};
}

QVariantList EisService::activeFitParameterRows() const
{
    return parameterRowsFromFitMap(activeFitResult());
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

bool EisService::cppCircuitEditorEnabled() const
{
    return qEnvironmentVariableIntValue("EC_EIS_DISABLE_CPP_CIRCUIT_EDITOR") == 0;
}

void EisService::prepareCircuitEditorSession(const CircuitEditorSessionInput &input)
{
    m_circuitEditor.reloadUserDefinedElements();
    m_circuitEditor.setPreviewDataRows(input.previewDataRows);
    m_circuitEditor.setNumPerDecade(input.numPerDecade > 0 ? input.numPerDecade : 10);
    m_circuitEditor.loadFromCdc(input.initialCdc);
}

void EisService::prepareCircuitEditor(const QString &initialCdc,
                                      const QVariantList &previewDataRows,
                                      int numPerDecade)
{
    CircuitEditorSessionInput input;
    input.initialCdc = initialCdc;
    input.previewDataRows = previewDataRows;
    input.numPerDecade = numPerDecade;
    prepareCircuitEditorSession(input);
}

bool EisService::parseCircuitEditorCdc(const QString &cdc)
{
    m_circuitEditor.parseCdcInput(cdc.trimmed());
    return m_circuitEditor.circuitValid();
}

QVariantMap EisService::circuitPreviewFromCdc(const QString &cdc) const
{
    QString err;
    return EisCircuitGraphCore::previewLayoutFromCdc(cdc, &err);
}

void EisService::scheduleCircuitPreviewLayout(const QString &cdc)
{
    const QString trimmed = cdc.trimmed();
    QMetaObject::invokeMethod(
        this, [this, trimmed]() { requestCircuitPreviewLayout(trimmed); }, Qt::QueuedConnection);
}

void EisService::requestCircuitPreviewLayout(const QString &cdc)
{
    const QString trimmed = cdc.trimmed();
    m_circuitPreviewRequestCdc = trimmed;
    if (trimmed.isEmpty()) {
        m_circuitPreviewWatcher.cancel();
        m_circuitPreviewCdc.clear();
        m_circuitPreviewLayout.clear();
        emit circuitPreviewLayoutChanged();
        return;
    }
    if (trimmed == m_circuitPreviewCdc) {
        const QVariantList nodes = m_circuitPreviewLayout.value(QStringLiteral("nodes")).toList();
        if (!nodes.isEmpty()) {
            emit circuitPreviewLayoutChanged();
            return;
        }
    }
    if (autotestMode() && !autotestUseRealCircuitParser() && !integrationTestMode()) {
        m_circuitPreviewCdc = trimmed;
        m_circuitPreviewLayout = autotestStubCircuitLayout();
        QTimer::singleShot(0, this, [this, trimmed]() {
            qInfo().noquote() << "[eis.service] circuitPreviewLayout ready (autotest stub) cdc="
                              << trimmed << "nodes="
                              << m_circuitPreviewLayout.value(QStringLiteral("nodes")).toList().size();
            emit circuitPreviewLayoutChanged();
        });
        return;
    }
    m_circuitPreviewWatcher.cancel();
    const QFuture<QVariantMap> future = QtConcurrent::run(circuitLayoutFromCdc, trimmed);
    m_circuitPreviewWatcher.setFuture(future);
}

void EisService::onCircuitPreviewLayoutFinished()
{
    if (m_circuitPreviewWatcher.isCanceled())
        return;
    const QString requested = m_circuitPreviewRequestCdc.trimmed();
    if (requested.isEmpty())
        return;
    m_circuitPreviewCdc = requested;
    m_circuitPreviewLayout = m_circuitPreviewWatcher.result();
    qInfo().noquote() << "[eis.service] circuitPreviewLayout ready cdc=" << requested
                      << "nodes="
                      << m_circuitPreviewLayout.value(QStringLiteral("nodes")).toList().size();
    emit circuitPreviewLayoutChanged();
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
    if (enriched.previewCdc.isEmpty())
        enriched.previewCdc = enriched.fit.value(QStringLiteral("cdc")).toString();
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
