#include "EisCeresFitter.h"
#include "EisDataSet.h"
#include "EisImpedanceCore.h"
#include "EisTypes.h"

#include <QtCore/QFile>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>

#include <cmath>
#include <cstdlib>

namespace {

constexpr double kPi = 3.14159265358979323846;

bool nearlyEqual(double a, double b, double relTol = 0.05, double absTol = 1e-6)
{
    if (!std::isfinite(a) || !std::isfinite(b))
        return false;
    return std::abs(a - b) <= absTol
           || std::abs(a - b) <= relTol * std::max(std::abs(a), std::abs(b));
}

Ms::EisDataSet syntheticRqData()
{
    Ms::EisDataSet ds;
    ds.uuid = QStringLiteral("rq-synthetic");
    ds.label = QStringLiteral("RQ synthetic");
    for (int i = 0; i < 25; ++i) {
        const double freq = std::pow(10.0, 5.0 - i * 0.2);
        ds.frequencies.append(freq);
        const double w = 2.0 * kPi * freq * 2.5e-5;
        ds.realImpedances.append(100.0 + 200.0 / (1.0 + w * w));
        ds.imagImpedances.append(-200.0 * w / (1.0 + w * w));
    }
    return ds;
}

Ms::EisDataSet loadDearEisFixture(const QString &path, QString *errorOut)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        if (errorOut)
            *errorOut = QStringLiteral("Cannot open fixture: %1").arg(path);
        return {};
    }
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject()) {
        if (errorOut)
            *errorOut = QStringLiteral("Invalid fixture JSON");
        return {};
    }
    const QJsonObject root = doc.object();
    Ms::EisDataSet ds;
    ds.label = root.value(QStringLiteral("label")).toString(QStringLiteral("DearEIS fixture"));
    const QJsonArray freqs = root.value(QStringLiteral("frequencies")).toArray();
    const QJsonArray re = root.value(QStringLiteral("real")).toArray();
    const QJsonArray im = root.value(QStringLiteral("imaginary")).toArray();
    if (freqs.size() != re.size() || freqs.size() != im.size() || freqs.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Fixture arrays mismatch or empty");
        return {};
    }
    for (int i = 0; i < freqs.size(); ++i) {
        ds.frequencies.append(freqs.at(i).toDouble());
        ds.realImpedances.append(re.at(i).toDouble());
        ds.imagImpedances.append(im.at(i).toDouble());
    }
    return ds;
}

Ms::EisDataSet dearEisFixtureFromSimulation(QString *errorOut)
{
    // DearEIS tests/test_api.py TestFitting — spectrum generated from known parameters.
    const QString cdc = QStringLiteral(
        "R{R=90}(R{R=230}C{C=7.8E-7})(R{R=570}W{Y=4.25E-4})");
    const auto params = Ms::EisImpedanceCore::circuitParameters(cdc);
    if (!params.ok) {
        if (errorOut)
            *errorOut = params.error;
        return {};
    }
    QVector<double> freqs;
    for (int i = 0; i < 58; ++i)
        freqs.append(std::pow(10.0, 4.0 - i * 0.1));
    const auto sim = Ms::EisImpedanceCore::simulate(cdc, params.parameters, freqs, 0);
    if (!sim.ok || sim.lineRows.size() != freqs.size()) {
        if (errorOut)
            *errorOut = sim.error.isEmpty() ? QStringLiteral("simulate failed") : sim.error;
        return {};
    }
    Ms::EisDataSet ds;
    ds.label = QStringLiteral("DearEIS TestFitting synthetic");
    for (int i = 0; i < freqs.size(); ++i) {
        const QVariantMap row = sim.lineRows.at(i).toMap();
        ds.frequencies.append(freqs.at(i));
        ds.realImpedances.append(row.value(QStringLiteral("re")).toDouble());
        ds.imagImpedances.append(-row.value(QStringLiteral("negIm")).toDouble());
    }
    return ds;
}

double parameterValue(const QVariantMap &fit, const QString &element, const QString &key)
{
    return fit.value(QStringLiteral("parameters"))
        .toMap()
        .value(element)
        .toMap()
        .value(key)
        .toMap()
        .value(QStringLiteral("value"))
        .toDouble();
}

int failures = 0;

void expectTrue(bool ok, const char *msg)
{
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", msg);
        ++failures;
    }
}

} // namespace

int main()
{
    if (!Ms::EisCeresFitter::isAvailable()) {
        std::fprintf(stderr, "SKIP: EisCeresFitter unavailable\n");
        return EXIT_SUCCESS;
    }

    {
        Ms::EisFitSettingsDto settings;
        settings.cdc = QStringLiteral("R(RQ)");
        settings.weight = Ms::EisFitWeight::Modulus;
        settings.method = Ms::EisCnlsMethod::LeastSq;
        settings.maxNfev = 400;
        const Ms::EisDataSet ds = syntheticRqData();
        QString err;
        const QVariantMap fit = Ms::EisCeresFitter::fit(ds, settings, &err);
        expectTrue(!fit.isEmpty(), "R(RQ) modulus fit should succeed");
        expectTrue(fit.value(QStringLiteral("method")).toString() == QStringLiteral("leastsq"),
                   "resolved method should be leastsq (LM)");
        const double pseudo = fit.value(QStringLiteral("pseudo_chisqr")).toDouble();
        expectTrue(pseudo >= 0.0 && pseudo < 1e-2, "R(RQ) pseudo_chisqr should be small");
        const QVariantList markers = fit.value(QStringLiteral("marker_rows")).toList();
        const QVariantList lineRows = fit.value(QStringLiteral("rows")).toList();
        expectTrue(markers.size() == ds.frequencies.size(), "marker_rows count");
        expectTrue(lineRows.size() > markers.size(), "interpolated rows > marker rows");
    }

    {
        Ms::EisFitSettingsDto settings;
        settings.cdc = QStringLiteral("[R]");
        settings.weight = Ms::EisFitWeight::Unity;
        settings.maxNfev = 50;
        Ms::EisDataSet ds;
        ds.frequencies = {1.0, 10.0, 100.0};
        ds.realImpedances = {1000.0, 1000.0, 1000.0};
        ds.imagImpedances = {0.0, 0.0, 0.0};
        QString err;
        const QVariantMap fit = Ms::EisCeresFitter::fit(ds, settings, &err);
        expectTrue(!fit.isEmpty(), "[R] unity fit");
        const double pseudo = fit.value(QStringLiteral("pseudo_chisqr")).toDouble();
        expectTrue(pseudo < 1e-20, "perfect [R] fit pseudo_chisqr ~ 0");
    }

    {
        QString simErr;
        Ms::EisDataSet ds = dearEisFixtureFromSimulation(&simErr);
        if (ds.frequencies.isEmpty()) {
            std::fprintf(stderr, "SKIP DearEIS fixture: %s\n", simErr.toUtf8().constData());
        } else {
            Ms::EisFitSettingsDto settings;
            settings.cdc = QStringLiteral("R{R=90}(R{R=230}C{C=7.8E-7})(R{R=570}W{Y=4.25E-4})");
            settings.weight = Ms::EisFitWeight::Proportional;
            settings.method = Ms::EisCnlsMethod::LeastSquares;
            settings.maxNfev = 500;
            QString err;
            const QVariantMap fit = Ms::EisCeresFitter::fit(ds, settings, &err);
            expectTrue(!fit.isEmpty(), "DearEIS TestFitting CDC fit");
            if (!fit.isEmpty()) {
                expectTrue(nearlyEqual(parameterValue(fit, QStringLiteral("R_1"), QStringLiteral("R")),
                                       90.0, 0.15),
                           "R_1.R near 90 ohm");
                expectTrue(nearlyEqual(parameterValue(fit, QStringLiteral("R_2"), QStringLiteral("R")),
                                       230.0, 0.15),
                           "R_2.R near 230 ohm");
                expectTrue(nearlyEqual(parameterValue(fit, QStringLiteral("C_1"), QStringLiteral("C")),
                                       7.8e-7, 0.2),
                           "C_1.C near 7.8e-7 F");
                expectTrue(fit.value(QStringLiteral("weight")).toString() == QStringLiteral("proportional"),
                           "weight tag proportional");
            }
        }
    }

    if (failures == 0) {
        std::fprintf(stderr, "[fit-regression] OK\n");
        return EXIT_SUCCESS;
    }
    std::fprintf(stderr, "[fit-regression] %d failure(s)\n", failures);
    return EXIT_FAILURE;
}
