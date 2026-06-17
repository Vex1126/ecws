#include "EisImpedanceCoreInternal.h"

#include <cmath>

namespace Ms {

namespace EisImpDetail {

/** s = jω · (L² R_i Y)^(1 + 1/n) — pyimpspec blocking porous-electrode scale. */
Complex tlmBlockingScale(double omega, double ri, double y, double n, double len)
{
    if (omega <= 0 || ri <= 0 || y <= 0 || len <= 0 || n <= 0)
        return Complex(0.0, 0.0);
    const double geom = std::pow(len * len * ri * y, 1.0 + 1.0 / n);
    return Complex(0.0, omega) * geom;
}

Complex tlmPorousBlockingOpen(double omega, double ri, double y, double n, double len)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    if (std::abs(s) < 1e-30)
        return Complex(ri, 0.0);
    const Complex u = std::pow(s, n / 2.0);
    return ri * std::pow(s, -n / 2.0) * complexCoth(u);
}

Complex tlmPorousBlockingShort(double omega, double ri, double y, double n, double len)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    if (std::abs(s) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex u = std::pow(s, n / 2.0);
    const Complex den = u * complexCoth(u);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return ri / den;
}

Complex tlmPorousBlockingCpe(double omega, double ri, double y, double n, double len, double yB,
                             double nB)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    const Complex u = std::pow(s, n / 2.0);
    const Complex uc = u * complexCoth(u);
    Complex zb = ri * yB * jOmegaPow(omega, nB);
    if (std::abs(zb) < 1e-30)
        zb = Complex(1e-30, 0.0);
    const Complex num = Complex(1.0, 0.0) + uc / zb;
    const Complex den = uc + std::pow(s, n) / zb;
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return ri * num / den;
}

Complex tlmNonblockingLambda(double omega, double ri, double rct, double y, double n)
{
    if (omega <= 0 || ri <= 0 || rct <= 0 || y <= 0 || n <= 0)
        return Complex(0.0, 0.0);
    const Complex den = ri * (rct * y * jOmegaPow(omega, n) + Complex(1.0, 0.0));
    if (std::abs(den) < 1e-30)
        return Complex(0.0, 0.0);
    return std::sqrt(Complex(rct, 0.0) / den);
}

Complex tlmPorousNonblockingShort(double omega, double ri, double rct, double y, double n,
                                  double len)
{
    const Complex lambda = tlmNonblockingLambda(omega, ri, rct, y, n);
    if (std::abs(lambda) < 1e-30)
        return Complex(1e30, 0.0);
    return ri * lambda * std::tanh(Complex(len, 0.0) / lambda);
}

Complex tlmPorousNonblockingOpen(double omega, double ri, double rct, double y, double n,
                                 double len)
{
    if (omega <= 0 || ri <= 0 || rct <= 0 || y <= 0 || len <= 0 || n <= 0)
        return Complex(1e30, 0.0);
    const double rcBase = std::pow(rct * y, 1.0 + 1.0 / n);
    const Complex wScaled = Complex(0.0, omega) * rcBase;
    const Complex p = std::pow(wScaled, n) + Complex(1.0, 0.0);
    if (std::abs(p) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex zCore = std::sqrt(Complex(rct * ri, 0.0) / p);

    const double lBase = std::pow(len * len * ri * y, 1.0 + 1.0 / n);
    const double rcOverL = std::pow(rct * y / len, 1.0 + 1.0 / n);
    const Complex ratio = Complex(rcOverL / lBase, 0.0);
    const Complex factor = std::pow(ratio, n / 2.0);
    if (std::abs(factor) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex cothArg = std::sqrt(p) / factor;
    return zCore * complexCoth(cothArg);
}

Complex tlmPorousNonblockingCpe(double omega, double ri, double rct, double y, double n, double len,
                                double rB, double yB, double nB)
{
    const Complex lambda = tlmNonblockingLambda(omega, ri, rct, y, n);
    if (std::abs(lambda) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex ctTerm = rct * y * jOmegaPow(omega, n) + Complex(1.0, 0.0);
    const Complex innerB = rB * yB * jOmegaPow(omega, nB) + Complex(1.0, 0.0);
    const Complex ratio = Complex(len, 0.0) / lambda;
    const Complex c = complexCoth(ratio);
    const Complex num = Complex(rB, 0.0) * c + ri * lambda * innerB;
    const Complex den = Complex(rB, 0.0) * lambda * ctTerm + rct * innerB * c;
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return rct * num / den;
}

void applyTlmDefaults(const QString &symbol, QHash<QString, double> *values)
{
    if (!values->contains(QStringLiteral("R_i"))) {
        if (values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R_i"), values->value(QStringLiteral("R")));
        else
            values->insert(QStringLiteral("R_i"), 1.0);
    }
    if (!values->contains(QStringLiteral("Y")))
        values->insert(QStringLiteral("Y"), 0.005);
    if (!values->contains(QStringLiteral("n")))
        values->insert(QStringLiteral("n"), 0.8);
    if (!values->contains(QStringLiteral("L")))
        values->insert(QStringLiteral("L"), values->value(QStringLiteral("l"), 1.0));

    const QString sym = symbol;
    if (sym == QLatin1String("Tlmbq") || sym == QLatin1String("Tlmnq")) {
        if (!values->contains(QStringLiteral("Y_B")))
            values->insert(QStringLiteral("Y_B"), sym == QLatin1String("Tlmbq") ? 0.01 : 0.1);
        if (!values->contains(QStringLiteral("n_B")))
            values->insert(QStringLiteral("n_B"), sym == QLatin1String("Tlmbq") ? 0.7 : 0.7);
    }
    if (sym == QLatin1String("Tlmno") || sym == QLatin1String("Tlmnq")
        || sym == QLatin1String("Tlmns")) {
        if (!values->contains(QStringLiteral("R_ct")))
            values->insert(QStringLiteral("R_ct"), 3.0);
    }
    if (sym == QLatin1String("Tlmnq")) {
        if (!values->contains(QStringLiteral("R_B")))
            values->insert(QStringLiteral("R_B"), 5.0);
    }
}

Complex tlmVariantImpedance(const QString &sym, const QHash<QString, double> &v, double omega)
{
    const double ri = paramValue(v, {QStringLiteral("R_i"), QStringLiteral("R")}, 1.0);
    const double y = paramValue(v, {QStringLiteral("Y")}, 0.005);
    const double n = paramValue(v, {QStringLiteral("n")}, 0.8);
    const double len = paramValue(v, {QStringLiteral("L"), QStringLiteral("l")}, 1.0);

    if (sym == QLatin1String("Tlmbo"))
        return tlmPorousBlockingOpen(omega, ri, y, n, len);
    if (sym == QLatin1String("Tlmbs"))
        return tlmPorousBlockingShort(omega, ri, y, n, len);
    if (sym == QLatin1String("Tlmbq")) {
        return tlmPorousBlockingCpe(omega, ri, y, n, len,
                                    paramValue(v, {QStringLiteral("Y_B")}, 0.01),
                                    paramValue(v, {QStringLiteral("n_B")}, 0.7));
    }
    const double rct = paramValue(v, {QStringLiteral("R_ct")}, 3.0);
    if (sym == QLatin1String("Tlmno"))
        return tlmPorousNonblockingOpen(omega, ri, rct, y, n, len);
    if (sym == QLatin1String("Tlmns"))
        return tlmPorousNonblockingShort(omega, ri, rct, y, n, len);
    if (sym == QLatin1String("Tlmnq")) {
        return tlmPorousNonblockingCpe(omega, ri, rct, y, n, len,
                                       paramValue(v, {QStringLiteral("R_B")}, 5.0),
                                       paramValue(v, {QStringLiteral("Y_B")}, 0.1),
                                       paramValue(v, {QStringLiteral("n_B")}, 0.7));
    }
    return tlmPorousBlockingOpen(omega, ri, y, n, len);
}

/** G: Z = 1 / (Y · (k + jω)^n) — pyimpspec Gerischer. */
Complex gerischerImpedance(double omega, double Y, double k, double n)
{
    if (omega <= 0 || Y <= 0)
        return Complex(1e30, 0.0);
    const Complex base(k, omega);
    const Complex den = Y * std::pow(base, n);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return 1.0 / den;
}

Complex gerischerAltImpedance(double omega, double R, double tau, double n)
{
    if (omega <= 0 || R <= 0 || tau <= 0)
        return Complex(1e30, 0.0);
    const Complex base(1.0, omega * tau);
    const Complex den = std::pow(base, n);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return R / den;
}

Complex havriliakNegamiImpedance(double omega, double dC, double tau, double a, double b)
{
    if (omega <= 0 || dC <= 0 || tau <= 0)
        return Complex(1e30, 0.0);
    const Complex jwt = jOmegaPow(omega * tau, a);
    const Complex num = std::pow(jwt + Complex(1.0, 0.0), b);
    const Complex den(0.0, omega * dC);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return num / den;
}

Complex havriliakNegamiAltImpedance(double omega, double R, double tau, double a, double b)
{
    if (omega <= 0 || R <= 0 || tau <= 0)
        return Complex(1e30, 0.0);
    const Complex jwt = jOmegaPow(omega * tau, a);
    const Complex den = std::pow(jwt + Complex(1.0, 0.0), b);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return R / den;
}

Complex modifiedInductorImpedance(double omega, double L, double n)
{
    if (omega <= 0 || L <= 0)
        return Complex(0.0, 0.0);
    return L * jOmegaPow(omega, n);
}

Complex deLevieImpedance(double omega, double Ri, double Rr, double Y, double n, double d)
{
    if (omega <= 0 || Ri <= 0 || Rr <= 0 || Y <= 0 || d <= 0)
        return Complex(1e30, 0.0);
    const Complex inner = Y * jOmegaPow(omega, n) + Complex(1.0, 0.0);
    const Complex sqrtInner = std::sqrt(inner);
    if (std::abs(sqrtInner) < 1e-30)
        return Complex(1e30, 0.0);
    const double ratio = std::sqrt(Ri / Rr);
    const Complex arg = ratio * d * sqrtInner;
    const Complex th = std::tanh(arg);
    if (std::abs(th) < 1e-30)
        return Complex(1e30, 0.0);
    return (std::sqrt(Ri * Rr) / th) / sqrtInner;
}


} // namespace EisImpDetail

} // namespace Ms
