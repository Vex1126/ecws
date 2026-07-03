#include "EisImpedanceCoreInternal.h"

#include <cmath>

namespace Ms {

namespace EisImpDetail {


using Complex = std::complex<double>;

void applyDefaultsForSymbol(const QString &symbol, QHash<QString, double> *values);

EisCdcAst normalizedCircuitAst(const QString &cdc, QString *errorOut);

Complex seriesCombine(const QVector<Complex> &parts)
{
    Complex z(0.0, 0.0);
    for (const Complex &p : parts)
        z += p;
    return z;
}

Complex parallelCombine(const QVector<Complex> &parts)
{
    Complex y(0.0, 0.0);
    for (const Complex &p : parts) {
        if (std::abs(p) < 1e-30)
            return Complex(1e30, 0.0);
        y += 1.0 / p;
    }
    if (std::abs(y) < 1e-30)
        return Complex(1e30, 0.0);
    return 1.0 / y;
}

Complex cpeImpedance(double omega, double T, double n)
{
    if (omega <= 0 || T <= 0)
        return Complex(1e30, 0.0);
    const double mag = std::pow(omega, n);
    const double phi = n * (M_PI * 0.5);
    const Complex denom = T * mag * std::exp(Complex(0.0, phi));
    return 1.0 / denom;
}

Complex warburgSemiInfinite(double omega, double Y, double n)
{
    if (omega <= 0 || Y <= 0 || n < 0 || n > 1)
        return Complex(0.0, 0.0);
    const Complex denominator = Y * jOmegaPow(omega, n);
    return std::abs(denominator) < 1e-30 ? Complex(1e30, 0.0)
                                         : Complex(1.0, 0.0) / denominator;
}

Complex warburgFiniteOpen(double omega, double Y, double B, double n)
{
    if (omega <= 0 || Y <= 0 || B < 0 || n < 0 || n > 1)
        return Complex(0.0, 0.0);
    const Complex numeratorArgument = std::pow(Complex(0.0, B * omega), n);
    const Complex denominator = std::pow(Complex(0.0, Y * omega), n);
    if (std::abs(denominator) < 1e-30)
        return Complex(1e30, 0.0);
    return complexCoth(numeratorArgument) / denominator;
}

Complex warburgFiniteShort(double omega, double Y, double B, double n)
{
    if (omega <= 0 || Y <= 0 || B < 0 || n < 0 || n > 1)
        return Complex(0.0, 0.0);
    const Complex numeratorArgument = std::pow(Complex(0.0, B * omega), n);
    const Complex denominator = std::pow(Complex(0.0, Y * omega), n);
    if (std::abs(denominator) < 1e-30)
        return Complex(1e30, 0.0);
    return std::tanh(numeratorArgument) / denominator;
}

Complex jOmegaPow(double omega, double exponent)
{
    if (omega <= 0)
        return Complex(0.0, 0.0);
    const double mag = std::pow(omega, exponent);
    const double phi = exponent * (M_PI * 0.5);
    return mag * std::exp(Complex(0.0, phi));
}

double paramValue(const QHash<QString, double> &values, const QStringList &keys, double fallback)
{
    for (const QString &key : keys) {
        if (values.contains(key))
            return values.value(key);
    }
    return fallback;
}

Complex complexCoth(const Complex &z)
{
    if (std::abs(z) < 1e-14)
        return Complex(1e30, 0.0);
    const Complex th = std::tanh(z);
    if (std::abs(th) < 1e-30)
        return Complex(1e30, 0.0);
    return Complex(1.0, 0.0) / th;
}


} // namespace EisImpDetail

} // namespace Ms
