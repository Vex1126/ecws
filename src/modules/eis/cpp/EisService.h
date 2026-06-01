#pragma once

#include "EisEngine.h"
#include "EisProject.h"

#include <QtCore/QObject>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

/**
 * QML facade aligned with DearEIS:
 * - deareis.api.{parse_data, fit_circuit, simulate_spectrum}
 * - deareis.program.{data_sets, fitting, simulation}
 * - deareis.data.Project
 *
 * Numerics use a built-in Randles model; swap EisEngine for pyimpspec when available.
 */
class EisService : public QObject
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

    Q_INVOKABLE QStringList cnlsMethodLabels() const;
    Q_INVOKABLE QStringList fitWeightLabels() const;
    Q_INVOKABLE QVariantMap defaultFitSettings() const;
    Q_INVOKABLE QVariantMap defaultSimulationSettings() const;

    // --- Project (deareis.program + Project) ---
    Q_INVOKABLE void initDemoDataSet();
    Q_INVOKABLE void newProject();
    Q_INVOKABLE bool loadProject(const QString &path);
    Q_INVOKABLE bool saveProject(const QString &path);
    Q_INVOKABLE bool validateCdc(const QString &cdc);
    /** DearEIS CircuitPreview.update(circuit) — node graph for QML preview */
    Q_INVOKABLE QVariantMap circuitPreviewFromCdc(const QString &cdc) const;

    // --- Data sets tab (deareis.program.data_sets) ---
    Q_INVOKABLE QVariantList parseDataFiles(const QStringList &paths);
    Q_INVOKABLE bool loadDataSetFiles(const QStringList &paths);
    Q_INVOKABLE bool deleteDataSet(const QString &uuid);
    Q_INVOKABLE void selectDataSet(const QString &uuid);
    Q_INVOKABLE bool renameDataSet(const QString &uuid, const QString &label);
    Q_INVOKABLE bool toggleDataPoint(int index, bool hidden);
    Q_INVOKABLE bool applyDataSetMask(const QVariantMap &maskByIndex);
    Q_INVOKABLE QVariantList spectrumRowsForDataSet(const QString &uuid) const;
    Q_INVOKABLE QVariantList spectrumRowsForSimulation(const QString &simulationUuid) const;
    Q_INVOKABLE QVariantList spectrumRowsForFit(const QString &dataUuid, const QString &fitUuid) const;

    // --- Fitting tab (deareis.program.fitting) ---
    Q_INVOKABLE bool performFit(const QVariantMap &settings, int numProcs = -1);
    Q_INVOKABLE bool deleteFitResult(const QString &fitUuid);
    Q_INVOKABLE void selectFitResult(const QString &fitUuid);
    Q_INVOKABLE void applyFitSettings(const QVariantMap &settings);

    // --- Simulation tab (deareis.program.simulation) ---
    Q_INVOKABLE bool performSimulation(const QVariantMap &settings);
    Q_INVOKABLE bool deleteSimulationResult(const QString &simulationUuid);
    Q_INVOKABLE void selectSimulationResult(const QString &simulationUuid);
    Q_INVOKABLE void applySimulationSettings(const QVariantMap &settings);
    Q_INVOKABLE bool loadSimulationAsDataSet(const QString &simulationUuid, double noisePct = 0);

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
    void fitFinished(const QVariantMap &result);
    void simulationFinished(const QVariantMap &result);
    void errorOccurred(const QString &message);

private:
    void setBusy(bool busy);
    void setLastError(const QString &message);
    void refreshSpectrumRows();
    static QVariantList rowsFromDataSet(const EisDataSet &ds);
    static EisFitSettingsDto fitSettingsFromMap(const QVariantMap &map);
    static EisSimulationSettingsDto simulationSettingsFromMap(const QVariantMap &map);

    EisProject m_project;
    QString m_activeDataSetUuid;
    QString m_activeFitUuid;
    QString m_activeSimulationUuid;
    QVariantList m_spectrumRows;
    QVariantMap m_pendingFitSettings;
    QVariantMap m_pendingSimulationSettings;
    bool m_busy = false;
    QString m_lastError;
};

} // namespace Ms
