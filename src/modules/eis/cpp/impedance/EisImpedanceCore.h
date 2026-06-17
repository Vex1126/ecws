#pragma once

#include "EisCdcAst.h"

#include <QHash>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

namespace Ms {

/** Built-in element Z(ω) + CDC AST evaluation (no pyimpspec). P0/P1 + Tlm 族。 */
class EisImpedanceCore
{
public:
    struct CircuitParametersResult {
        bool ok = false;
        QString error;
        QVariantList parameters;
        QString basicCdc;
        QString extendedCdc;
    };

    struct SimulateResult {
        bool ok = false;
        QString error;
        QVariantList markerRows;
        QVariantList lineRows;
        QString extendedCdc;
    };

    static CircuitParametersResult circuitParameters(const QString &basicCdc);
    static SimulateResult simulate(const QString &basicCdc, const QVariantList &parameters,
                                   const QVector<double> &markerFrequencies, int numPerDecade);

    static QVector<double> defaultFrequencyLine(const QVector<double> &markerFrequencies,
                                                int numPerDecade);
    static QVector<double> interpolateFrequencyLine(const QVector<double> &markerFrequencies,
                                                    int numPerDecade);

    static bool isElementSupportedInCpp(const QString &symbol);
};

} // namespace Ms
