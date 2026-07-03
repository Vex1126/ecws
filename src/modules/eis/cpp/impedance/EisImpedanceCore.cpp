#include "EisImpedanceCore.h"
#include "EisImpedanceCoreInternal.h"

#include <QtGlobal>
#include <QSet>

#include <algorithm>
#include <cmath>

using namespace Ms::EisImpDetail;

namespace Ms {

bool EisImpedanceCore::isElementSupportedInCpp(const QString &symbol)
{
    if (symbol == QLatin1String("RW") || symbol == QLatin1String("RC")
        || symbol == QLatin1String("RQ") || symbol == QLatin1String("RL"))
        return true;
    EisElementRegistry::ElementDef def;
    if (!EisElementRegistry::instance().lookup(symbol, &def))
        return false;
    if (def.isContainer)
        return true;
    if (def.category == QLatin1String("user") && !def.innerCdc.isEmpty())
        return true;
    return def.cppImpedance;
}

QVector<double> EisImpedanceCore::defaultFrequencyLine(const QVector<double> &markerFrequencies,
                                                        int numPerDecade)
{
    Q_UNUSED(markerFrequencies);
    const double fmax = 1e6;
    const double fmin = 1e-3;
    const double logMin = std::log10(fmin);
    const double logMax = std::log10(fmax);
    const int decades = std::max(1, static_cast<int>(std::ceil(logMax - logMin)));
    const int count = std::max(2, decades * std::max(1, numPerDecade) + 1);
    QVector<double> out;
    out.reserve(count);
    for (int i = 0; i < count; ++i) {
        const double t = static_cast<double>(i) / static_cast<double>(count - 1);
        out.append(std::pow(10.0, logMin + t * (logMax - logMin)));
    }
    return out;
}

QVector<double> EisImpedanceCore::interpolateFrequencyLine(const QVector<double> &markerFrequencies,
                                                           int numPerDecade)
{
    if (markerFrequencies.size() < 2)
        return markerFrequencies;
    QVector<double> sorted = markerFrequencies;
    std::sort(sorted.begin(), sorted.end(), std::greater<double>());
    const double fmin = sorted.last();
    const double fmax = sorted.first();
    if (fmin <= 0 || fmax <= 0)
        return markerFrequencies;
    const double logMin = std::log10(fmin);
    const double logMax = std::log10(fmax);
    const double decades = logMax - logMin;
    const int count =
        std::max(static_cast<int>(sorted.size()),
                 static_cast<int>(decades * std::max(1, numPerDecade)) + 1);
    QVector<double> out;
    out.reserve(count);
    for (int i = 0; i < count; ++i) {
        const double t = static_cast<double>(i) / static_cast<double>(count - 1);
        out.append(std::pow(10.0, logMax + t * (logMin - logMax)));
    }
    return out;
}

EisImpedanceCore::CircuitParametersResult EisImpedanceCore::circuitParameters(const QString &basicCdc)
{
    CircuitParametersResult result;
    QString err;
    const EisCdcAst root = normalizedCircuitAst(basicCdc, &err);
    if (root.children.isEmpty() && root.element.isEmpty()) {
        result.error = err.isEmpty() ? QStringLiteral("Invalid CDC") : err;
        return result;
    }

    QHash<QString, int> counters;
    QVector<ElementInstance> instances;
    collectElements(root, &counters, &instances, true);
    for (const ElementInstance &inst : instances) {
        if (!isElementSupportedInCpp(inst.symbol)) {
            result.error = QStringLiteral("Element %1 is not supported in C++ preview (use pyimpspec)")
                                 .arg(inst.symbol);
            return result;
        }
    }

    result.parameters = parametersFromInstances(instances);
    result.basicCdc = basicCdc.trimmed();
    result.extendedCdc = buildExtendedCdcFromAst(root, instances);
    result.ok = !result.parameters.isEmpty();
    if (!result.ok)
        result.error = QStringLiteral("No parameters for circuit");
    return result;
}

EisImpedanceCore::SimulateResult EisImpedanceCore::simulate(const QString &basicCdc,
                                                            const QVariantList &parameters,
                                                            const QVector<double> &markerFrequencies,
                                                            int numPerDecade)
{
    SimulateResult result;
    QString err;
    const EisCdcAst root = normalizedCircuitAst(basicCdc, &err);
    if (root.children.isEmpty() && root.element.isEmpty()) {
        result.error = err.isEmpty() ? QStringLiteral("Invalid CDC") : err;
        return result;
    }

    QHash<QString, int> counters;
    QVector<ElementInstance> instances;
    collectElements(root, &counters, &instances);
    for (const ElementInstance &inst : instances) {
        if (!isElementSupportedInCpp(inst.symbol)) {
            result.error = QStringLiteral("Element %1 is not supported in C++ preview").arg(inst.symbol);
            return result;
        }
    }
    applyParameterOverrides(&instances, parameters);

    QVector<double> line =
        markerFrequencies.isEmpty()
            ? defaultFrequencyLine(markerFrequencies, numPerDecade)
            : interpolateFrequencyLine(markerFrequencies, numPerDecade);
    if (line.isEmpty())
        line = defaultFrequencyLine({}, numPerDecade);

    QVariantList lineRows;
    lineRows.reserve(line.size());
    int rowIndex = 1;
    for (double f : line) {
        EvalContext ctx(instances);
        ctx.setOmega(2.0 * M_PI * f);
        const Complex z = ctx.eval(root);
        lineRows.append(spectrumRow(rowIndex++, f, z));
    }

    QVariantList markerRows;
    if (!markerFrequencies.isEmpty()) {
        int mi = 1;
        for (double f : markerFrequencies) {
            if (f <= 0)
                continue;
            EvalContext ctx(instances);
            ctx.setOmega(2.0 * M_PI * f);
            markerRows.append(spectrumRow(mi++, f, ctx.eval(root)));
        }
    }

    result.markerRows = markerRows;
    result.lineRows = lineRows;
    result.extendedCdc = buildExtendedCdcFromAst(root, instances);
    result.ok = true;
    return result;
}

} // namespace Ms
