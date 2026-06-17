#include "EisImpedanceCoreInternal.h"

#include <cmath>

namespace Ms {

namespace EisImpDetail {

Complex evalSubcircuitCdc(const QString &cdc, double omega);

double extractTlmInterfacialY(const QHash<QString, double> &vals,
                              const QHash<QString, QString> &subs)
{
    double y = paramValue(vals, {QStringLiteral("Y")}, 0.005);
    const QString zeta = subs.value(QStringLiteral("Zeta"), QStringLiteral("[Q]"));
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(zeta, &elem);
    if (elem == QLatin1String("Q") && p.contains(QStringLiteral("Y")))
        y = p.value(QStringLiteral("Y"));
    return y;
}

double extractTlmInterfacialN(const QHash<QString, double> &vals,
                              const QHash<QString, QString> &subs)
{
    double n = paramValue(vals, {QStringLiteral("n")}, 0.8);
    const QString zeta = subs.value(QStringLiteral("Zeta"), QStringLiteral("[Q]"));
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(zeta, &elem);
    if (elem == QLatin1String("Q") && p.contains(QStringLiteral("n")))
        n = p.value(QStringLiteral("n"));
    return n;
}

double extractTlmIonicResistance(const ElementInstance &inst)
{
    const QHash<QString, double> &v = inst.values;
    if (v.contains(QStringLiteral("R_i")))
        return v.value(QStringLiteral("R_i"));
    const QString x1 = inst.tlmSubCircuits.value(QStringLiteral("X_1"), QStringLiteral("[R]"));
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(x1, &elem);
    if (elem == QLatin1String("R"))
        return p.value(QStringLiteral("R"), 1.0);
    return 1.0;
}

Complex evalTlmBoundaryImpedance(const QString &spec, double omega)
{
    if (isTlmBoundaryOpen(spec))
        return Complex(1e30, 0.0);
    if (isTlmBoundaryShort(spec))
        return Complex(0.0, 0.0);
    return evalSubcircuitCdc(wrapSubcircuitCdc(spec), omega);
}

Complex tlmUniformLineTerminated(double omega, double ri, double y, double n, double len,
                                 Complex zLoad)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    if (std::abs(s) < 1e-30)
        return Complex(ri, 0.0);
    const Complex u = std::pow(s, n / 2.0);
    if (std::abs(u) < 1e-30)
        return Complex(ri, 0.0);
    const Complex z0 = ri / u;
    const Complex th = std::tanh(u);
    if (std::isinf(zLoad.real()) || std::abs(zLoad) > 1e20)
        return z0 / th;
    if (std::abs(zLoad) < 1e-30)
        return z0 * th;
    return z0 * (zLoad + z0 * th) / (z0 + zLoad * th);
}

bool tlmHasNonblockingConfig(const ElementInstance &inst)
{
    if (inst.values.contains(QStringLiteral("R_ct")))
        return true;
    const QString zeta = inst.tlmSubCircuits.value(QStringLiteral("Zeta"));
    return zeta.contains(QStringLiteral("RQ"), Qt::CaseInsensitive)
           || zeta.contains(QStringLiteral("Zarc"), Qt::CaseInsensitive)
           || zeta.contains(QStringLiteral("(R"), Qt::CaseInsensitive);
}

void extractInnerBoundaryCpe(const ElementInstance &inst, const QString &zB, double *yB,
                             double *nB)
{
    *yB = paramValue(inst.values, {QStringLiteral("Y_B")}, 0.01);
    *nB = paramValue(inst.values, {QStringLiteral("n_B")}, 0.7);
    if (zB.isEmpty())
        return;
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(zB, &elem);
    if (elem == QLatin1String("Q")) {
        if (p.contains(QStringLiteral("Y")))
            *yB = p.value(QStringLiteral("Y"));
        if (p.contains(QStringLiteral("n")))
            *nB = p.value(QStringLiteral("n"));
    }
}

Complex tlmContainerImpedance(const ElementInstance &inst, double omega)
{
    const double len = paramValue(inst.values, {QStringLiteral("L"), QStringLiteral("l")}, 1.0);
    const double ri = extractTlmIonicResistance(inst);
    const double y = extractTlmInterfacialY(inst.values, inst.tlmSubCircuits);
    const double n = extractTlmInterfacialN(inst.values, inst.tlmSubCircuits);
    const QString zB = inst.tlmSubCircuits.value(QStringLiteral("Z_B"));

    if (tlmHasNonblockingConfig(inst)) {
        const double rct = paramValue(inst.values, {QStringLiteral("R_ct")}, 3.0);
        if (isTlmBoundaryShort(zB))
            return tlmPorousNonblockingShort(omega, ri, rct, y, n, len);
        if (tlmSubcircuitLooksLikeCpe(zB)) {
            double yB = 0.01;
            double nB = 0.7;
            extractInnerBoundaryCpe(inst, zB, &yB, &nB);
            const double rB = paramValue(inst.values, {QStringLiteral("R_B")}, 5.0);
            return tlmPorousNonblockingCpe(omega, ri, rct, y, n, len, rB, yB, nB);
        }
        return tlmPorousNonblockingOpen(omega, ri, rct, y, n, len);
    }

    if (tlmSubcircuitLooksLikeCpe(zB) && !isTlmBoundaryShort(zB)) {
        double yB = 0.01;
        double nB = 0.7;
        extractInnerBoundaryCpe(inst, zB, &yB, &nB);
        return tlmPorousBlockingCpe(omega, ri, y, n, len, yB, nB);
    }
    if (isTlmBoundaryShort(zB))
        return tlmPorousBlockingShort(omega, ri, y, n, len);

    const Complex zLoad = evalTlmBoundaryImpedance(zB, omega);
    return tlmUniformLineTerminated(omega, ri, y, n, len, zLoad);
}


} // namespace EisImpDetail

} // namespace Ms
