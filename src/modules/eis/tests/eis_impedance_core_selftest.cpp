/**
 * C++ impedance preview (no pyimpspec): P0 elements + probe frequencies.
 */
#include "EisElementRegistry.h"
#include "EisImpedanceCore.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <complex>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <functional>

using namespace Ms;
using Complex = std::complex<double>;

namespace {
constexpr double kPi = 3.14159265358979323846;
} // namespace

static int g_failures = 0;

static QString resolveRepoRoot()
{
    const QByteArray env = qgetenv("EC_EIS_GOLDEN_DIR");
    if (!env.isEmpty()) {
        const QDir d(QString::fromUtf8(env));
        if (d.exists(QStringLiteral("golden/manifest.json")))
            return d.absolutePath();
    }
    QDir d(QCoreApplication::applicationDirPath());
    for (int i = 0; i < 8; ++i) {
        if (d.exists(QStringLiteral("golden/manifest.json")))
            return d.absolutePath();
        if (!d.cdUp())
            break;
    }
    return {};
}

static void expectNear(const char *id, double actual, double expected, double relTol)
{
    const double denom = std::max(std::abs(expected), 1e-12);
    if (std::abs(actual - expected) / denom > relTol) {
        std::fprintf(stderr, "[%s] expected %g got %g\n", id, expected, actual);
        ++g_failures;
    }
}

static void probeP0Element(const char *label, const QString &cdc, double freqHz,
                         double expectRe, double expectIm, double relTol = 1e-5)
{
    const auto params = EisImpedanceCore::circuitParameters(cdc);
    if (!params.ok) {
        std::fprintf(stderr, "[%s] params failed: %s\n", label, params.error.toUtf8().constData());
        ++g_failures;
        return;
    }
    const QVector<double> freqs{freqHz};
    const auto sim = EisImpedanceCore::simulate(cdc, params.parameters, freqs, 0);
    if (!sim.ok || sim.lineRows.isEmpty()) {
        std::fprintf(stderr, "[%s] sim failed: %s\n", label, sim.error.toUtf8().constData());
        ++g_failures;
        return;
    }
    const QVariantMap row = sim.lineRows.front().toMap();
    const double re = row.value(QStringLiteral("re")).toDouble();
    const double negIm = row.value(QStringLiteral("negIm")).toDouble();
    expectNear(label, re, expectRe, relTol);
    expectNear((QString(label) + "-negIm").toUtf8().constData(), negIm, -expectIm, relTol);
    std::fprintf(stderr, "[%s] OK Re=%g negIm=%g\n", label, re, negIm);
}

static Complex jOmegaPow(double omega, double exponent)
{
    if (omega <= 0)
        return Complex(0.0, 0.0);
    const double mag = std::pow(omega, exponent);
    const double phi = exponent * (kPi * 0.5);
    return mag * std::exp(Complex(0.0, phi));
}

static void probeP1AgainstFormula(const char *label, const QString &cdc,
                                const std::function<Complex(double)> &expectedAtOmega,
                                double freqHz = 1.0, double relTol = 1e-4)
{
    const double omega = 2.0 * kPi * freqHz;
    const Complex expect = expectedAtOmega(omega);
    probeP0Element(label, cdc, freqHz, expect.real(), expect.imag(), relTol);
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    const QString repoRoot = resolveRepoRoot();
    if (!repoRoot.isEmpty()) {
        const QString userJson =
            repoRoot + QStringLiteral("/src/modules/eis/scripts/user_defined_elements.json.example");
        qputenv("EC_HOST_USER_ELEMENTS", userJson.toUtf8());
        EisElementRegistry::instance().reloadUserDefined();
    }

#include "eis_impedance_core_selftest_cases.inc"
}
