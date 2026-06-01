#pragma once

#include "EisDataSet.h"
#include "EisTypes.h"

#include <QJsonObject>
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
    double maxFrequencyHz = 10000.0;
    int numPerDecade = 10;
};

class EisEngine
{
public:
    /** deareis.api.parse_data */
    static QVector<EisDataSet> parseDataFiles(const QStringList &paths, QString *errorOut = nullptr);

    /** deareis.api.fit_circuit */
    static QVariantMap fitCircuit(const EisDataSet &data, const EisFitSettingsDto &settings,
                                  int numProcs = -1, QString *errorOut = nullptr);

    /** deareis.api.simulate_spectrum */
    static QVariantMap simulateSpectrum(const EisSimulationSettingsDto &settings,
                                      QString *errorOut = nullptr);

    static bool validateCdc(const QString &cdc, QString *errorOut = nullptr);

    static QVector<double> logFrequencies(double minHz, double maxHz, int numPerDecade);
    static void randlesImpedance(const QVector<double> &freq, double rs, double rct, double c,
                                 QVector<double> *reOut, QVector<double> *imOut);
};

} // namespace Ms
