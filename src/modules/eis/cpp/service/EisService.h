#pragma once

#include "EisCircuitEditor.h"
#include "EisEngine.h"
#include "eis/ICircuitEditorHost.h"
#include "EisProject.h"

#include <QtCore/QFuture>
#include <QtCore/QFutureWatcher>
#include <QtCore/QObject>
#include <memory>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

/** Result of deareis.api.fit_circuit run off the GUI thread (deareis.program.fitting). */
struct EisFitJobResult {
    /** Scalar/metadata only — spectrum rows kept in fitRows to shrink cross-thread copies. */
    QVariantMap fit;
    QVariantList fitRows;
    QVariantList fitMarkerRows;
    QString error;
    /** Precomputed off GUI thread — circuitPreviewFromCdc from QML overflows primary-host stack. */
    QVariantMap circuitPreviewLayout;
    QString previewCdc;
    bool success() const { return !fit.isEmpty(); }
};

/** Result of deareis.api.simulate_spectrum run off the GUI thread (deareis.program.simulation). */
struct EisSimulationJobResult {
    QVariantMap simulation;
    QString error;
    bool success() const { return !simulation.isEmpty(); }
};

/** Result of deareis.api.parse_data run off the GUI thread (deareis.program.data_sets). */
struct EisLoadDataJobResult {
    QVector<EisDataSet> parsed;
    QString error;
    bool success() const { return !parsed.isEmpty(); }
};

/**
 * QML facade aligned with DearEIS:
 * - deareis.api.{parse_data, fit_circuit, simulate_spectrum}
 * - deareis.program.{data_sets, fitting, simulation}
 * - deareis.data.Project
 *
 * Fitting: Ceres Solver + pyimpspec (arbitrary CDC); Randles fallback when unavailable.
 */
class EisService : public QObject, public ICircuitEditorHost
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString projectLabel READ projectLabel NOTIFY projectChanged)
    Q_PROPERTY(QString projectUuid READ projectUuid NOTIFY projectChanged)
    Q_PROPERTY(QString activeDataSetUuid READ activeDataSetUuid WRITE setActiveDataSetUuid NOTIFY activeDataSetChanged)
    Q_PROPERTY(QString activeFitUuid READ activeFitUuid NOTIFY activeFitChanged)
    Q_PROPERTY(QString activeSimulationUuid READ activeSimulationUuid NOTIFY activeSimulationChanged)
    Q_PROPERTY(QVariantList dataSetSummaries READ dataSetSummaries NOTIFY dataSetsChanged)
    Q_PROPERTY(QVariantList spectrumRows READ spectrumRows NOTIFY spectrumRowsChanged)
    Q_PROPERTY(QVariantList fitSummaries READ fitSummaries NOTIFY fitsChanged)
    Q_PROPERTY(QVariantList simulationSummaries READ simulationSummaries NOTIFY simulationsChanged)
    Q_PROPERTY(QVariantMap activeFitResult READ activeFitResult NOTIFY activeFitChanged)
    Q_PROPERTY(QVariantMap activeSimulationResult READ activeSimulationResult NOTIFY activeSimulationChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)
    Q_PROPERTY(QVariantMap circuitPreviewLayout READ circuitPreviewLayout NOTIFY circuitPreviewLayoutChanged)
    Q_PROPERTY(QString circuitPreviewCdc READ circuitPreviewCdc NOTIFY circuitPreviewLayoutChanged)
    /** Set EC_EIS_AUTOTEST=1 for eis_fitting_ui_selftest (automated perform-fit). */
    Q_PROPERTY(bool autotestMode READ autotestMode CONSTANT)
    /** Set EC_EIS_INTEGRATION_TEST=1 — production circuit path + real fromCdc (no perform-fit). */
    Q_PROPERTY(bool integrationTestMode READ integrationTestMode CONSTANT)
    Q_PROPERTY(QString integrationTestCdc READ integrationTestCdc CONSTANT)
    Q_PROPERTY(EisCircuitEditor *circuitEditor READ circuitEditor CONSTANT)
    /** Phase 9 — false when EC_EIS_DISABLE_CPP_CIRCUIT_EDITOR=1 */
    Q_PROPERTY(bool cppCircuitEditorEnabled READ cppCircuitEditorEnabled CONSTANT)

public:
    explicit EisService(QObject *parent = nullptr);
    static EisService *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine);

    QString projectLabel() const;
    QString projectUuid() const;
    QString activeDataSetUuid() const;
    void setActiveDataSetUuid(const QString &uuid);
    QString activeFitUuid() const;
    QString activeSimulationUuid() const;
    QVariantList dataSetSummaries() const;
    QVariantList spectrumRows() const;
    QVariantList fitSummaries() const;
    QVariantList simulationSummaries() const;
    QVariantMap activeFitResult() const;
    QVariantMap activeSimulationResult() const;
    bool busy() const { return m_busy; }
    QString lastError() const { return m_lastError; }
    QVariantMap circuitPreviewLayout() const { return m_circuitPreviewLayout; }
    QString circuitPreviewCdc() const { return m_circuitPreviewCdc; }
    bool autotestMode() const;
    bool integrationTestMode() const;
    QString integrationTestCdc() const;
    EisCircuitEditor *circuitEditor() { return &m_circuitEditor; }
    bool cppCircuitEditorEnabled() const override;

    void prepareCircuitEditorSession(const CircuitEditorSessionInput &input) override;
    Q_INVOKABLE void prepareCircuitEditor(const QString &initialCdc,
                                          const QVariantList &previewDataRows = {},
                                          int numPerDecade = 10);
    /** Parse CDC input in the circuit editor and refresh graph + derived CDC fields. */
    Q_INVOKABLE bool parseCircuitEditorCdc(const QString &cdc);

    Q_INVOKABLE QStringList cnlsMethodLabels() const;
    Q_INVOKABLE QStringList fitWeightLabels() const;
    Q_INVOKABLE QVariantMap defaultFitSettings() const;
    Q_INVOKABLE QVariantMap defaultSimulationSettings() const;
    /** Last settings edited in the Fitting / Simulation tabs (survives QML Loader teardown). */
    Q_INVOKABLE QVariantMap pendingFitSettings() const;
    Q_INVOKABLE QVariantMap pendingSimulationSettings() const;

    // --- Project (deareis.program + Project) ---
    Q_INVOKABLE void initDemoDataSet();
    Q_INVOKABLE void newProject();
    Q_INVOKABLE bool loadProject(const QString &path);
    Q_INVOKABLE bool saveProject(const QString &path);
    Q_INVOKABLE bool validateCdc(const QString &cdc);
    /** DearEIS CircuitPreview.update(circuit) — node graph for QML preview */
    Q_INVOKABLE QVariantMap circuitPreviewFromCdc(const QString &cdc) const;
    /** Async layout for QML (fromCdc on GUI thread overflows primary-host stack). */
    Q_INVOKABLE void requestCircuitPreviewLayout(const QString &cdc);
    /** Queued wrapper — prefer this from QML instead of requestCircuitPreviewLayout. */
    Q_INVOKABLE void scheduleCircuitPreviewLayout(const QString &cdc);

    // --- Data sets tab (deareis.program.data_sets) ---
    Q_INVOKABLE QVariantList parseDataFiles(const QStringList &paths);
    Q_INVOKABLE bool loadDataSetFiles(const QStringList &paths);
    Q_INVOKABLE bool deleteDataSet(const QString &uuid);
    Q_INVOKABLE void selectDataSet(const QString &uuid);
    Q_INVOKABLE bool renameDataSet(const QString &uuid, const QString &label);
    Q_INVOKABLE bool toggleDataPoint(int index, bool hidden);
    Q_INVOKABLE bool applyDataSetMask(const QVariantMap &maskByIndex);
    Q_INVOKABLE bool applyDataSetMaskForUuid(const QString &uuid, const QVariantMap &maskByIndex);
    /** DearEIS Process menu — data set preprocessing. */
    Q_INVOKABLE bool dataSetsShareFrequencies(const QStringList &uuids) const;
    Q_INVOKABLE QVariantList dataSetUuidsCompatibleWith(const QString &targetUuid) const;
    Q_INVOKABLE QVariantList fitResultsForDataSet(const QString &dataUuid) const;
    Q_INVOKABLE QVariantList previewAverageDataSets(const QStringList &uuids) const;
    Q_INVOKABLE QVariantList previewParallelImpedance(const QString &uuid,
                                                      const QVariantMap &options) const;
    Q_INVOKABLE QVariantList previewSubtractImpedance(const QString &uuid,
                                                      const QVariantMap &options) const;
    Q_INVOKABLE bool averageDataSets(const QStringList &uuids, const QString &label);
    Q_INVOKABLE bool copyDataSetMaskFrom(const QString &targetUuid, const QString &sourceUuid);
    Q_INVOKABLE bool toggleDataSetMaskRange(const QString &uuid, int fromIndex, int toIndex,
                                            bool excludeAll, bool includeAll);
    Q_INVOKABLE bool interpolateDataSet(const QString &uuid, const QVariantMap &options);
    Q_INVOKABLE bool addParallelImpedanceToDataSet(const QString &uuid, const QVariantMap &options);
    Q_INVOKABLE bool subtractImpedanceFromDataSet(const QString &uuid, const QVariantMap &options);
    Q_INVOKABLE QVariantList spectrumRowsForDataSetUuid(const QString &uuid) const;
    Q_INVOKABLE QVariantList spectrumRowsForDataSet(const QString &uuid) const;
    Q_INVOKABLE QVariantList spectrumRowsForSimulation(const QString &simulationUuid) const;
    Q_INVOKABLE QVariantList spectrumMarkerRowsForSimulation(const QString &simulationUuid) const;
    Q_INVOKABLE QVariantList spectrumRowsForFit(const QString &dataUuid, const QString &fitUuid) const;
    Q_INVOKABLE QVariantList spectrumMarkerRowsForFit(const QString &dataUuid,
                                                      const QString &fitUuid) const;
    /** Precomputed table rows for QML (avoids deep JS walks on fit complete). */
    Q_INVOKABLE QVariantList activeFitParameterRows() const;

    /** DearEIS FitSimOutput labels (fitting: all; simulation: no statistics). */
    Q_INVOKABLE QStringList fitSimOutputLabels(bool includeStatistics) const;
    Q_INVOKABLE QString buildFitSimOutput(int outputIndex, bool isFit) const;
    Q_INVOKABLE bool copyFitSimOutputToClipboard(int outputIndex, bool isFit);
    /** DearEIS COPY_PLOT_DATA — active data + fit overlay (nyquist / bode / impedance / residuals). */
    Q_INVOKABLE bool copyFitPlotToClipboard(const QString &plotKind, bool useAdmittance);

    // --- Fitting tab (deareis.program.fitting) ---
    Q_INVOKABLE bool performFit(const QVariantMap &settings, int numProcs = -1);
    /** DearEIS batch-perform-action — fit same settings on multiple data sets sequentially. */
    Q_INVOKABLE bool performBatchFit(const QStringList &dataSetUuids, const QVariantMap &settings,
                                     int numProcs = -1);
    /** DearEIS assert_fit_up_to_date — empty if fit matches current data set. */
    Q_INVOKABLE QString fitValidityWarning(const QString &dataUuid, const QString &fitUuid) const;
    /** DearEIS APPLY_DATA_SET_MASK from fit result snapshot. */
    Q_INVOKABLE bool applyFitMaskToDataSet(const QString &dataUuid, const QString &fitUuid);
    Q_INVOKABLE bool deleteFitResult(const QString &fitUuid);
    Q_INVOKABLE void selectFitResult(const QString &fitUuid);
    Q_INVOKABLE void applyFitSettings(const QVariantMap &settings);

    // --- Simulation tab (deareis.program.simulation) ---
    Q_INVOKABLE bool performSimulation(const QVariantMap &settings);
    Q_INVOKABLE bool deleteSimulationResult(const QString &simulationUuid);
    Q_INVOKABLE void selectSimulationResult(const QString &simulationUuid);
    Q_INVOKABLE void applySimulationSettings(const QVariantMap &settings);
    Q_INVOKABLE bool loadSimulationAsDataSet(const QString &simulationUuid, double noisePct = 0);

private slots:
    void startPerformFitJob();
    void runPerformFitCompute();
    void applyPendingPerformFitResult();
    void onPerformSimulationFinished();
    void onLoadDataSetFilesFinished();
    void onCircuitPreviewLayoutFinished();

signals:
    void projectChanged();
    void dataSetsChanged();
    void activeDataSetChanged();
    void spectrumRowsChanged();
    void fitsChanged();
    void activeFitChanged();
    void simulationsChanged();
    void activeSimulationChanged();
    void busyChanged();
    void lastErrorChanged();
    void fitFinished();
    void batchFitProgress(int completed, int total);
    void batchFitFinished();
    void circuitPreviewLayoutChanged();
    void simulationFinished(const QVariantMap &result);
    /** DearEIS load_data_set_files → SELECT_DATA_SET — refresh data sets tab once. */
    void dataSetsLoaded();
    void errorOccurred(const QString &message);

private:
    void setBusy(bool busy);
    void setLastError(const QString &message);
    void refreshSpectrumRows();
    /** DearEIS FittingTab.select_fit_result — apply fit to project and notify UI once. */
    void applyPerformFitResult(const QString &dataSetUuid, const EisFitJobResult &result,
                               const EisDataSet &sourceData);
    /** DearEIS SimulationTab.select_simulation_result — apply sim to project and notify UI once. */
    void applyPerformSimulationResult(const EisSimulationJobResult &result);
    void applyLoadDataSetFilesResult(const EisLoadDataJobResult &result);
    bool isPerformFitRunning() const;
    bool isPerformSimulationRunning() const;
    bool isLoadDataSetFilesRunning() const;
    bool isBackgroundTaskRunning() const;
    static QVariantMap slimFitMapForQml(const QVariantMap &full);
    static QVariantList rowsFromDataSet(const EisDataSet &ds);
    static EisFitSettingsDto fitSettingsFromMap(const QVariantMap &map);
    static EisSimulationSettingsDto simulationSettingsFromMap(const QVariantMap &map);
    bool commitProcessedDataSet(const EisDataSet &ds, bool selectNew = true);
    void advanceBatchFitQueue();

    EisCircuitEditor m_circuitEditor{this};
    EisProject m_project;
    QString m_activeDataSetUuid;
    QString m_activeFitUuid;
    QString m_activeSimulationUuid;
    QVariantList m_spectrumRows;
    QVariantMap m_pendingFitSettings;
    QVariantMap m_pendingSimulationSettings;
    bool m_busy = false;
    QString m_performFitDataSetUuid;
    QString m_pendingFitApplyDataSetUuid;
    EisDataSet m_performFitDataCopy;
    EisFitSettingsDto m_performFitDto;
    int m_performFitNumProcs = -1;
    bool m_performFitJobActive = false;
    QStringList m_batchFitQueue;
    QVariantMap m_batchFitSettings;
    int m_batchFitNumProcs = -1;
    bool m_batchFitRunning = false;
    int m_batchFitTotal = 0;
    std::unique_ptr<EisFitJobResult> m_pendingFitResult;
    QFutureWatcher<EisSimulationJobResult> m_performSimulationWatcher;
    QFutureWatcher<EisLoadDataJobResult> m_loadDataWatcher;
    QFutureWatcher<QVariantMap> m_circuitPreviewWatcher;
    QString m_circuitPreviewRequestCdc;
    QString m_lastError;
    QVariantMap m_circuitPreviewLayout;
    QString m_circuitPreviewCdc;
};

} // namespace Ms
