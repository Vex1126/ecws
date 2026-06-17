#include "EisCircuitValidator.h"

#include "EisCdcAst.h"
#include "EisImpedanceCore.h"

#include <cmath>

namespace Ms {

bool EisCircuitValidator::validate(const QString &cdc, QString *errorOut,
                                   const EisCircuitValidatorOptions &options)
{
    const QString trimmed = cdc.trimmed();
    if (trimmed.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("CDC is empty");
        return false;
    }

    QString err;
    const EisCdcAst ast = parseCdcAstTree(trimmed, &err);
    if (!err.isEmpty()) {
        if (errorOut)
            *errorOut = err;
        return false;
    }

    // Empty circuit [] is valid (DearEIS: no fit until elements added).
    if (ast.children.isEmpty() && ast.element.isEmpty())
        return true;

    if (!options.probeImpedance)
        return true;

    const QString basic = astToBasicCdc(ast);
    const auto params = EisImpedanceCore::circuitParameters(basic);
    if (!params.ok) {
        if (errorOut)
            *errorOut = params.error;
        return false;
    }

    const QVector<double> probeF{1e-3, 1.0, 1e3};
    const auto sim =
        EisImpedanceCore::simulate(basic, params.parameters, probeF, 0);
    if (!sim.ok) {
        if (errorOut)
            *errorOut = sim.error;
        return false;
    }
    if (sim.lineRows.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Impedance probe returned no points");
        return false;
    }

    for (const QVariant &rowVar : sim.lineRows) {
        const QVariantMap row = rowVar.toMap();
        const double re = row.value(QStringLiteral("re")).toDouble();
        const double im = row.contains(QStringLiteral("im"))
                              ? row.value(QStringLiteral("im")).toDouble()
                              : -row.value(QStringLiteral("negIm")).toDouble();
        if (!std::isfinite(re) || !std::isfinite(im)) {
            if (errorOut)
                *errorOut = QStringLiteral("Non-finite impedance at probe frequency");
            return false;
        }
    }

    return true;
}

} // namespace Ms
