#include "EisEngine.h"

#include <QtCore/QCoreApplication>

#include <cmath>
#include <cstdio>
#include <cstdlib>

namespace {

int g_failures = 0;

void expectNear(const char *id, double actual, double expected, double relTol, double absTol = 1e-6)
{
    if (!std::isfinite(actual) || !std::isfinite(expected)) {
        std::fprintf(stderr, "[%s] non-finite actual=%g expected=%g\n", id, actual, expected);
        ++g_failures;
        return;
    }
    if (std::abs(actual - expected) > absTol
        && std::abs(actual - expected) > relTol * std::max(std::abs(expected), 1e-12)) {
        std::fprintf(stderr, "[%s] expected %g got %g\n", id, expected, actual);
        ++g_failures;
    }
}

double paramValue(const QVariantMap &params, const char *element, const char *key)
{
    const QVariantMap elem = params.value(QString::fromLatin1(element)).toMap();
    return elem.value(QString::fromLatin1(key)).toMap().value(QStringLiteral("value")).toDouble();
}

void testRandlesDefaultParameters()
{
    Ms::EisSimulationSettingsDto settings;
    settings.cdc = QStringLiteral("R([RW]C)");
    settings.minFrequencyHz = 0.01;
    settings.maxFrequencyHz = 1.0e5;
    settings.numPerDecade = 1;

    QString err;
    const QVariantMap result = Ms::EisEngine::simulateSpectrum(settings, &err);
    if (result.isEmpty()) {
        std::fprintf(stderr, "[simulate-default-params] simulate failed: %s\n", err.toUtf8().constData());
        ++g_failures;
        return;
    }

    const QVariantMap params = result.value(QStringLiteral("parameters")).toMap();
    // pyimpspec / DearEIS defaults for R([RW]C): R_1=R_2=1000 Ω, C_1=1e-6 F, W_1: Y=1e-3, n=0.5
    expectNear("simulate-default-R1", paramValue(params, "R_1", "R"), 1000.0, 0.0, 1e-9);
    expectNear("simulate-default-R2", paramValue(params, "R_2", "R"), 1000.0, 0.0, 1e-9);
    expectNear("simulate-default-C1", paramValue(params, "C_1", "C"), 1e-6, 0.0, 1e-12);
    expectNear("simulate-default-W1-Y", paramValue(params, "W_1", "Y"), 1e-3, 0.0, 1e-12);
    expectNear("simulate-default-W1-n", paramValue(params, "W_1", "n"), 0.5, 0.0, 1e-9);

    std::fprintf(stderr, "[simulate-default-params] OK R_1=%g R_2=%g C_1=%g W_1.Y=%g W_1.n=%g\n",
                 paramValue(params, "R_1", "R"), paramValue(params, "R_2", "R"),
                 paramValue(params, "C_1", "C"), paramValue(params, "W_1", "Y"),
                 paramValue(params, "W_1", "n"));
}

void testRandlesDefaultSimulation()
{
    Ms::EisSimulationSettingsDto settings;
    settings.cdc = QStringLiteral("R([RW]C)");
    settings.minFrequencyHz = 0.01;
    settings.maxFrequencyHz = 1.0e5;
    settings.numPerDecade = 1;

    QString err;
    const QVariantMap result = Ms::EisEngine::simulateSpectrum(settings, &err);
    if (result.isEmpty()) {
        std::fprintf(stderr, "[simulate-randles] failed: %s\n", err.toUtf8().constData());
        ++g_failures;
        return;
    }

    const QVariantList rows = result.value(QStringLiteral("rows")).toList();
    const QVariantList markers = result.value(QStringLiteral("marker_rows")).toList();
    if (rows.size() < 100) {
        std::fprintf(stderr, "[simulate-randles] plot rows too sparse: %d (expected >= 100)\n",
                     rows.size());
        ++g_failures;
    }
    if (markers.size() < 2) {
        std::fprintf(stderr, "[simulate-randles] marker rows too few: %d\n", markers.size());
        ++g_failures;
    }
    if (rows.size() < 3) {
        std::fprintf(stderr, "[simulate-randles] too few rows: %d\n", rows.size());
        ++g_failures;
        return;
    }

    const QVariantMap highF = rows.front().toMap();
    const QVariantMap lowF = rows.back().toMap();
    const double highRe = highF.value(QStringLiteral("re")).toDouble();
    const double lowRe = lowF.value(QStringLiteral("re")).toDouble();

    // High frequency: solution resistance dominates (~1000 Ω), not the old Randles fallback (~100 Ω).
    expectNear("simulate-randles-high-re", highRe, 1000.0, 0.05);
    // Low frequency: Warburg tail pushes Re well beyond the semicircle diameter (~2000 Ω).
    if (lowRe < 2500.0) {
        std::fprintf(stderr, "[simulate-randles-low-re] expected Warburg tail > 2500 got %g\n", lowRe);
        ++g_failures;
    }

    double maxNegPhase = 0.0;
    double minLogMod = 1e99;
    double maxLogMod = -1e99;
    for (const QVariant &v : rows) {
        const QVariantMap row = v.toMap();
        const double mod = row.value(QStringLiteral("mod")).toDouble();
        const double negPhase = row.value(QStringLiteral("negPhase")).toDouble();
        if (std::isfinite(mod) && mod > 0) {
            const double logMod = std::log10(mod);
            minLogMod = std::min(minLogMod, logMod);
            maxLogMod = std::max(maxLogMod, logMod);
        }
        if (std::isfinite(negPhase))
            maxNegPhase = std::max(maxNegPhase, negPhase);
    }
    if (maxNegPhase < 10.0) {
        std::fprintf(stderr, "[simulate-randles-bode-phase] expected peak > 10 deg got %g\n",
                     maxNegPhase);
        ++g_failures;
    }
    if (maxLogMod - minLogMod < 0.05) {
        std::fprintf(stderr,
                     "[simulate-randles-bode-mod] expected log10(Mod) span > 0.05 got %g\n",
                     maxLogMod - minLogMod);
        ++g_failures;
    }

    const Ms::EisSimulationPlotRows replot =
        Ms::EisEngine::computeSimulationPlotRows(result);
    if (!replot.ok || replot.lineRows.size() < 100) {
        std::fprintf(stderr, "[simulate-randles-replot] dense replot failed rows=%d\n",
                     replot.lineRows.size());
        ++g_failures;
    }

    std::fprintf(stderr, "[simulate-randles] OK rows=%d highRe=%g lowRe=%g phasePeak=%g logModSpan=%g\n",
                 rows.size(), highRe, lowRe, maxNegPhase, maxLogMod - minLogMod);
}

} // namespace

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    testRandlesDefaultParameters();
    testRandlesDefaultSimulation();
    if (g_failures != 0) {
        std::fprintf(stderr, "eis_simulation_selftest: %d failure(s)\n", g_failures);
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "eis_simulation_selftest: OK\n");
    return EXIT_SUCCESS;
}
