#pragma once

#include "EisDataSet.h"
#include "EisTypes.h"

#include <QJsonObject>
#include <QVariantList>
#include <QString>
#include <QVariantMap>

namespace Ms {

/** Mirrors deareis.api.{data,fitting,simulation} (C++ implementation; pyimpspec can replace later). */
struct EisFitSettingsDto {
    QString cdc;
    EisCnlsMethod method = EisCnlsMethod::Auto;
    EisFitWeight weight = EisFitWeight::Auto;
    int maxNfev = 1000;
    int timeoutSec = 0;
};

struct EisSimulationSettingsDto {
    QString cdc;
    double minFrequencyHz = 0.01;
    double maxFrequencyHz = 1.0e5;
    int numPerDecade = 1;
};

/** Dense line + sparse markers for Nyquist/Bode/Real&imag plots (DearEIS plot layers). */
struct EisSimulationPlotRows {
    QVariantList lineRows;
    QVariantList markerRows;
    QString extendedCdc;
    bool ok = false;
};

class EisEngine
{
public:
    /** DearEIS `num_per_decade_in_simulated_lines` default. */
    static constexpr int kSimulatedLinePointsPerDecade = 100;
    /** deareis.api.parse_data */
    static QVector<EisDataSet> parseDataFiles(const QStringList &paths, QString *errorOut = nullptr);

    /** deareis.api.fit_circuit */
    static QVariantMap fitCircuit(const EisDataSet &data, const EisFitSettingsDto &settings,
                                  int numProcs = -1, QString *errorOut = nullptr);

    /** deareis.api.simulate_spectrum */
    static QVariantMap simulateSpectrum(const EisSimulationSettingsDto &settings,
                                      QString *errorOut = nullptr);

    /** Recompute plot layers from a stored simulation result (CDC + settings). */
    static EisSimulationPlotRows computeSimulationPlotRows(const QVariantMap &stored,
                                                         QString *errorOut = nullptr);

    static EisSimulationSettingsDto simulationSettingsFromStored(const QVariantMap &stored);

    static bool validateCdc(const QString &cdc, QString *errorOut = nullptr);

    static QVector<double> logFrequencies(double minHz, double maxHz, int numPerDecade);
    static void randlesImpedance(const QVector<double> &freq, double rs, double rct, double c,
                                 QVector<double> *reOut, QVector<double> *imOut);

    /** DearEIS load_simulation_as_data_set — optional noise (% × |Z|) on Re/Im independently. */
    static EisDataSet dataSetFromSimulation(const QVariantMap &simulation, double noisePct = 0.0,
                                            QString *errorOut = nullptr, quint32 noiseSeed = 0);
};

} // namespace Ms
