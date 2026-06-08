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

    constexpr double f = 1.0;
    const double omega = 2.0 * kPi * f;

    probeP0Element("P0-R", QStringLiteral("[R]"), f, 1000.0, 0.0);
    probeP0Element("P0-C", QStringLiteral("[C]"), f, 0.0, -1.0 / (omega * 1e-6));
    probeP0Element("P0-L", QStringLiteral("[L]"), f, 0.0, omega * 1.0);

    {
        const QString cdc = QStringLiteral("[Q]");
        const auto params = EisImpedanceCore::circuitParameters(cdc);
        if (!params.ok) {
            std::fprintf(stderr, "[P0-Q] params failed\n");
            ++g_failures;
        } else {
            const QVector<double> freqs{f};
            const auto sim = EisImpedanceCore::simulate(cdc, params.parameters, freqs, 0);
            if (!sim.ok || sim.lineRows.isEmpty()) {
                std::fprintf(stderr, "[P0-Q] sim failed\n");
                ++g_failures;
            } else {
                const QVariantMap row = sim.lineRows.front().toMap();
                const double re = row.value(QStringLiteral("re")).toDouble();
                const double negIm = row.value(QStringLiteral("negIm")).toDouble();
                const double T = 1e-3;
                const double n = 0.8;
                const double mag = 1.0 / (T * std::pow(omega, n));
                const double phi = -n * kPi * 0.5;
                expectNear("P0-Q-re", re, mag * std::cos(phi), 1e-4);
                expectNear("P0-Q-negIm", negIm, -mag * std::sin(phi), 1e-4);
                std::fprintf(stderr, "[P0-Q] OK Re=%g negIm=%g\n", re, negIm);
            }
        }
    }

    {
        const QVector<double> freqs{f};
        const auto paramsWo = EisImpedanceCore::circuitParameters(QStringLiteral("[Wo]"));
        const auto paramsWs = EisImpedanceCore::circuitParameters(QStringLiteral("[Ws]"));
        const auto simWo =
            EisImpedanceCore::simulate(QStringLiteral("[Wo]"), paramsWo.parameters, freqs, 0);
        const auto simWs =
            EisImpedanceCore::simulate(QStringLiteral("[Ws]"), paramsWs.parameters, freqs, 0);
        if (!simWo.ok || !simWs.ok || simWo.lineRows.isEmpty() || simWs.lineRows.isEmpty()) {
            std::fprintf(stderr, "[P0-WoWs] sim failed\n");
            ++g_failures;
        } else {
            const double woRe = simWo.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double wsRe = simWs.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            if (std::abs(woRe - wsRe) < 1e-6) {
                std::fprintf(stderr, "[P0-WoWs] Wo and Ws must differ at 1 Hz\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[P0-WoWs] OK Wo.Re=%g Ws.Re=%g\n", woRe, wsRe);
            }
        }
    }

    probeP1AgainstFormula(
        "P1-G", QStringLiteral("[G]"),
        [](double w) {
            const Complex den = 1.0 * std::pow(Complex(1.0, w), 0.5);
            return 1.0 / den;
        });
    probeP1AgainstFormula(
        "P1-Ga", QStringLiteral("[Ga]"),
        [](double w) { return 1.0 / std::pow(Complex(1.0, w), 0.5); });
    probeP1AgainstFormula(
        "P1-H", QStringLiteral("[H]"),
        [](double w) {
            const Complex jwt = jOmegaPow(w, 0.9);
            const Complex num = std::pow(jwt + Complex(1.0, 0.0), 0.9);
            return num / Complex(0.0, w * 1e-6);
        });
    probeP1AgainstFormula(
        "P1-Ha", QStringLiteral("[Ha]"),
        [](double w) {
            const Complex jwt = jOmegaPow(w, 0.7);
            return 1.0 / std::pow(jwt + Complex(1.0, 0.0), 0.8);
        });
    probeP1AgainstFormula(
        "P1-La", QStringLiteral("[La]"),
        [](double w) { return 1e-6 * jOmegaPow(w, 0.95); });
    probeP1AgainstFormula(
        "P1-Ls", QStringLiteral("[Ls]"),
        [](double w) {
            const Complex inner = 0.01 * jOmegaPow(w, 0.8) + Complex(1.0, 0.0);
            const Complex sqrtInner = std::sqrt(inner);
            const double ratio = std::sqrt(10.0);
            const Complex arg = ratio * 0.2 * sqrtInner;
            return (std::sqrt(10.0) / std::tanh(arg)) / sqrtInner;
        });

    {
        const QString cdcG = QStringLiteral("G{Y=2,k=1,n=0.5}");
        const QString cdcGa = QStringLiteral("Ga{R=1,tau=0.25,n=0.5}");
        const auto paramsG = EisImpedanceCore::circuitParameters(cdcG);
        const auto paramsGa = EisImpedanceCore::circuitParameters(cdcGa);
        const auto simG = EisImpedanceCore::simulate(cdcG, paramsG.parameters, {f}, 0);
        const auto simGa = EisImpedanceCore::simulate(cdcGa, paramsGa.parameters, {f}, 0);
        if (!simG.ok || !simGa.ok || simG.lineRows.isEmpty() || simGa.lineRows.isEmpty()) {
            std::fprintf(stderr, "[P1-G-vs-Ga] sim failed\n");
            ++g_failures;
        } else {
            const double gRe = simG.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double gaRe =
                simGa.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            if (std::abs(gRe - gaRe) < 1e-6) {
                std::fprintf(stderr, "[P1-G-vs-Ga] G and Ga must differ at 1 Hz\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[P1-G-vs-Ga] OK G.Re=%g Ga.Re=%g\n", gRe, gaRe);
            }
        }
    }

    for (const QString &sym : EisElementRegistry::instance().tlmVariantSymbols()) {
        const QString cdc = QStringLiteral("[") + sym + QLatin1Char(']');
        const auto tlm = EisImpedanceCore::circuitParameters(cdc);
        if (!tlm.ok || tlm.parameters.isEmpty()) {
            std::fprintf(stderr, "[%s] params failed: %s\n", sym.toUtf8().constData(),
                         tlm.error.toUtf8().constData());
            ++g_failures;
            continue;
        }
        const auto sim = EisImpedanceCore::simulate(cdc, tlm.parameters, {}, 5);
        if (!sim.ok || sim.lineRows.isEmpty()) {
            std::fprintf(stderr, "[%s] sim failed: %s\n", sym.toUtf8().constData(),
                         sim.error.toUtf8().constData());
            ++g_failures;
        } else {
            std::fprintf(stderr, "[%s] OK rows=%d\n", sym.toUtf8().constData(),
                         sim.lineRows.size());
        }
    }

    // Tlm variants: formula spot-check (Tlmbo) + blocking open vs short must differ
    {
        const double fTlm = 10.0;
        const double w = 2.0 * kPi * fTlm;
        const double ri = 1.0;
        const double y = 0.005;
        const double n = 0.8;
        const double len = 1.0;
        const double geom = std::pow(len * len * ri * y, 1.0 + 1.0 / n);
        const Complex s = Complex(0.0, w) * geom;
        const Complex u = std::pow(s, n / 2.0);
        const Complex expectBo = ri * std::pow(s, -n / 2.0) * (Complex(1.0, 0.0) / std::tanh(u));
        probeP0Element("P2-Tlmbo", QStringLiteral("[Tlmbo]"), fTlm, expectBo.real(), expectBo.imag(),
                         1e-3);

        const auto simBo =
            EisImpedanceCore::simulate(QStringLiteral("[Tlmbo]"),
                                       EisImpedanceCore::circuitParameters(QStringLiteral("[Tlmbo]"))
                                           .parameters,
                                       {fTlm}, 0);
        const auto simBs =
            EisImpedanceCore::simulate(QStringLiteral("[Tlmbs]"),
                                       EisImpedanceCore::circuitParameters(QStringLiteral("[Tlmbs]"))
                                           .parameters,
                                       {fTlm}, 0);
        const auto simNo =
            EisImpedanceCore::simulate(QStringLiteral("[Tlmno]"),
                                       EisImpedanceCore::circuitParameters(QStringLiteral("[Tlmno]"))
                                           .parameters,
                                       {fTlm}, 0);
        const auto simNs =
            EisImpedanceCore::simulate(QStringLiteral("[Tlmns]"),
                                       EisImpedanceCore::circuitParameters(QStringLiteral("[Tlmns]"))
                                           .parameters,
                                       {fTlm}, 0);
        if (!simBo.ok || !simBs.ok || simBo.lineRows.isEmpty() || simBs.lineRows.isEmpty()) {
            std::fprintf(stderr, "[P2-Tlm-diff] sim failed\n");
            ++g_failures;
        } else {
            const double boRe =
                simBo.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double bsRe =
                simBs.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            if (std::abs(boRe - bsRe) < 1e-3) {
                std::fprintf(stderr, "[P2-Tlm-diff] Tlmbo and Tlmbs must differ at 10 Hz\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[P2-Tlm-diff] OK bo.Re=%g bs.Re=%g\n", boRe, bsRe);
            }
        }
        if (!simNo.ok || !simNs.ok || simNo.lineRows.isEmpty() || simNs.lineRows.isEmpty()) {
            std::fprintf(stderr, "[P2-Tlm-nb-diff] sim failed\n");
            ++g_failures;
        } else {
            const double noRe =
                simNo.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double nsRe =
                simNs.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            if (std::abs(noRe - nsRe) < 1e-3) {
                std::fprintf(stderr, "[P2-Tlm-nb-diff] Tlmno and Tlmns must differ at 10 Hz\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[P2-Tlm-nb-diff] OK no.Re=%g ns.Re=%g\n", noRe, nsRe);
            }
        }
    }

    {
        const double fTlm = 10.0;
        const auto paramsTlm =
            EisImpedanceCore::circuitParameters(QStringLiteral("[Tlm{Z_B=short}]"));
        const auto paramsBs = EisImpedanceCore::circuitParameters(QStringLiteral("[Tlmbs]"));
        const auto simTlm = EisImpedanceCore::simulate(QStringLiteral("[Tlm{Z_B=short}]"),
                                                        paramsTlm.parameters, {fTlm}, 0);
        const auto simBs =
            EisImpedanceCore::simulate(QStringLiteral("[Tlmbs]"), paramsBs.parameters, {fTlm}, 0);
        if (!simTlm.ok || !simBs.ok || simTlm.lineRows.isEmpty() || simBs.lineRows.isEmpty()) {
            std::fprintf(stderr, "[P2-Tlm-container] sim failed\n");
            ++g_failures;
        } else {
            const double zRe =
                simTlm.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double bsRe =
                simBs.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double denom = std::max(std::abs(bsRe), 1e-12);
            if (std::abs(zRe - bsRe) / denom > 0.05) {
                std::fprintf(stderr, "[P2-Tlm-container] Tlm{Z_B=short} vs Tlmbs Re %g vs %g\n",
                             zRe, bsRe);
                ++g_failures;
            } else {
                std::fprintf(stderr, "[P2-Tlm-container] OK Tlm short boundary matches Tlmbs\n");
            }
        }

        const auto paramsBare = EisImpedanceCore::circuitParameters(QStringLiteral("[Tlm]"));
        const auto paramsBo = EisImpedanceCore::circuitParameters(QStringLiteral("[Tlmbo]"));
        const auto simBare =
            EisImpedanceCore::simulate(QStringLiteral("[Tlm]"), paramsBare.parameters, {fTlm}, 0);
        const auto simBo =
            EisImpedanceCore::simulate(QStringLiteral("[Tlmbo]"), paramsBo.parameters, {fTlm}, 0);
        if (!simBare.ok || !simBo.ok || simBare.lineRows.isEmpty() || simBo.lineRows.isEmpty()) {
            std::fprintf(stderr, "[P2-Tlm-default] sim failed\n");
            ++g_failures;
        } else {
            const double bareRe =
                simBare.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double boRe =
                simBo.lineRows.front().toMap().value(QStringLiteral("re")).toDouble();
            const double denom = std::max(std::abs(boRe), 1e-12);
            if (std::abs(bareRe - boRe) / denom > 0.05) {
                std::fprintf(stderr, "[P2-Tlm-default] [Tlm] vs Tlmbo Re %g vs %g\n", bareRe,
                             boRe);
                ++g_failures;
            } else {
                std::fprintf(stderr, "[P2-Tlm-default] OK default [Tlm] matches Tlmbo\n");
            }
        }
    }

    {
        auto paramForKey = [](const QVariantList &params, const QString &key) -> QVariantMap {
            for (const QVariant &v : params) {
                const QVariantMap m = v.toMap();
                if (m.value(QStringLiteral("key")).toString() == key)
                    return m;
            }
            return {};
        };

        const auto g13 = EisImpedanceCore::circuitParameters(QStringLiteral("[R{R=25e3/20e3/30e3}]"));
        if (!g13.ok) {
            std::fprintf(stderr, "[ext-G13] params failed\n");
            ++g_failures;
        } else {
            const QVariantMap r = paramForKey(g13.parameters, QStringLiteral("R"));
            if (std::abs(r.value(QStringLiteral("value")).toDouble() - 25000.0) > 1.0
                || !r.value(QStringLiteral("lower_enabled")).toBool()
                || !r.value(QStringLiteral("upper_enabled")).toBool()
                || std::abs(r.value(QStringLiteral("lower_limit")).toDouble() - 20000.0) > 1.0
                || std::abs(r.value(QStringLiteral("upper_limit")).toDouble() - 30000.0) > 1.0) {
                std::fprintf(stderr, "[ext-G13] R limits mismatch\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[ext-G13] OK R val/limits\n");
            }
        }

        const auto g17 = EisImpedanceCore::circuitParameters(QStringLiteral("[R{R=2e3/inf/1e4}]"));
        if (!g17.ok) {
            std::fprintf(stderr, "[ext-G17] params failed\n");
            ++g_failures;
        } else {
            const QVariantMap r = paramForKey(g17.parameters, QStringLiteral("R"));
            if (std::abs(r.value(QStringLiteral("value")).toDouble() - 2000.0) > 1.0
                || r.value(QStringLiteral("lower_enabled")).toBool()
                || !r.value(QStringLiteral("upper_enabled")).toBool()
                || std::abs(r.value(QStringLiteral("upper_limit")).toDouble() - 10000.0) > 1.0) {
                std::fprintf(stderr, "[ext-G17] R inf-limit mismatch\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[ext-G17] OK R val/inf/up\n");
            }
        }

        const auto g14 = EisImpedanceCore::circuitParameters(
            QStringLiteral("[Q{Y=1e-5//1e-4,n=0.8F}]"));
        if (!g14.ok) {
            std::fprintf(stderr, "[ext-G14] params failed\n");
            ++g_failures;
        } else {
            const QVariantMap y = paramForKey(g14.parameters, QStringLiteral("Y"));
            const QVariantMap n = paramForKey(g14.parameters, QStringLiteral("n"));
            if (std::abs(y.value(QStringLiteral("value")).toDouble() - 1e-5) > 1e-12
                || !y.value(QStringLiteral("upper_enabled")).toBool()
                || std::abs(y.value(QStringLiteral("upper_limit")).toDouble() - 1e-4) > 1e-12
                || !n.value(QStringLiteral("fixed")).toBool()) {
                std::fprintf(stderr, "[ext-G14] Q Y/n mismatch\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[ext-G14] OK Q Y//up + n fixed\n");
            }
        }
    }

    if (!repoRoot.isEmpty()) {
        probeP0Element("user-MyR", QStringLiteral("[MyR]"), f, 1000.0, 0.0);
        const double omega = 2.0 * kPi * f;
        const double c = 1e-6;
        const double zRe = 1000.0;
        const double zIm = -1.0 / (omega * c);
        const double expectRe = zRe;
        const double expectIm = zIm;
        probeP0Element("user-MyRC", QStringLiteral("[MyRC]"), f, expectRe, expectIm, 1e-4);
    }

    return g_failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
