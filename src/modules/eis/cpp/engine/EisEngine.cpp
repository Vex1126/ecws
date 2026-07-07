#include "EisEngine.h"
#include "EisEngineInternal.h"

#include "EisCircuitValidator.h"
#include "EisCeresFitter.h"
#include "EisImpedanceCore.h"

#include <QDateTime>
#include <QJsonArray>
#include <QUuid>

#include <algorithm>
#include <cmath>
#include <random>

using namespace Ms::EisEngineDetail;

namespace Ms {

namespace {

QVariantList rowsToProjectFormat(const QVariantList &coreRows)
{
    QVariantList out;
    out.reserve(coreRows.size());
    for (int i = 0; i < coreRows.size(); ++i) {
        const QVariantMap row = coreRows.at(i).toMap();
        const double f = row.value(QStringLiteral("freq")).toDouble();
        const double re = row.value(QStringLiteral("re")).toDouble();
        const double im = row.contains(QStringLiteral("im"))
                              ? row.value(QStringLiteral("im")).toDouble()
                              : -row.value(QStringLiteral("negIm")).toDouble();
        out.append(spectrumRowToVariantMap(i + 1, f, re, im, false));
    }
    return out;
}

QVariantMap parametersMapFromRows(const QVariantList &parameterRows)
{
    QVariantMap parameters;
    for (const QVariant &v : parameterRows) {
        const QVariantMap row = v.toMap();
        QVariantMap parameter;
        parameter.insert(QStringLiteral("value"), row.value(QStringLiteral("value")));
        parameter.insert(QStringLiteral("stderr"), 0.0);
        parameter.insert(QStringLiteral("fixed"), row.value(QStringLiteral("fixed")));
        parameter.insert(QStringLiteral("unit"), row.value(QStringLiteral("unit")));
        const QString element = row.value(QStringLiteral("element")).toString();
        const QString key = row.value(QStringLiteral("key")).toString();
        QVariantMap elementMap = parameters.value(element).toMap();
        elementMap.insert(key, parameter);
        parameters.insert(element, elementMap);
    }
    return parameters;
}

QVariantList simulationParameterRows(const QVariantMap &stored,
                                     const EisImpedanceCore::CircuitParametersResult &defaults)
{
    const QVariantList storedRows = stored.value(QStringLiteral("parameter_rows")).toList();
    if (!storedRows.isEmpty())
        return storedRows;
    return defaults.parameters;
}

} // namespace

EisSimulationSettingsDto EisEngine::simulationSettingsFromStored(const QVariantMap &stored)
{
    EisSimulationSettingsDto settings;
    const QVariantMap settingsMap = stored.value(QStringLiteral("settings")).toMap();
    settings.cdc = settingsMap.value(QStringLiteral("cdc")).toString().trimmed();
    if (settings.cdc.isEmpty())
        settings.cdc = stored.value(QStringLiteral("cdc")).toString().trimmed();
    settings.minFrequencyHz = settingsMap.value(QStringLiteral("min_frequency"), 0.01).toDouble();
    settings.maxFrequencyHz = settingsMap.value(QStringLiteral("max_frequency"), 1.0e5).toDouble();
    settings.numPerDecade = settingsMap.value(QStringLiteral("num_per_decade"), 1).toInt();
    return settings;
}

EisSimulationPlotRows EisEngine::computeSimulationPlotRows(const QVariantMap &stored,
                                                         QString *errorOut)
{
    EisSimulationPlotRows result;
    const EisSimulationSettingsDto settings = simulationSettingsFromStored(stored);
    if (settings.cdc.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Simulation CDC is empty");
        return result;
    }
    if (settings.minFrequencyHz == settings.maxFrequencyHz) {
        if (errorOut)
            *errorOut = QStringLiteral("min and max frequency must differ");
        return result;
    }

    const auto params = EisImpedanceCore::circuitParameters(settings.cdc);
    if (!params.ok) {
        if (errorOut)
            *errorOut = params.error.isEmpty() ? QStringLiteral("Invalid circuit parameters")
                                               : params.error;
        return result;
    }

    const QVariantList simulateParams = simulationParameterRows(stored, params);

    const QVector<double> markerFreq =
        logFrequencies(settings.minFrequencyHz, settings.maxFrequencyHz, settings.numPerDecade);
    if (markerFreq.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Could not generate frequency grid");
        return result;
    }

    const EisImpedanceCore::SimulateResult sim = EisImpedanceCore::simulate(
        settings.cdc, simulateParams, markerFreq, EisEngine::kSimulatedLinePointsPerDecade);
    if (!sim.ok || sim.lineRows.isEmpty()) {
        if (errorOut)
            *errorOut = sim.error.isEmpty() ? QStringLiteral("Simulation returned no impedance points")
                                            : sim.error;
        return result;
    }

    result.lineRows = rowsToProjectFormat(sim.lineRows);
    const QVariantList &sparseCore =
        sim.markerRows.isEmpty() ? sim.lineRows : sim.markerRows;
    result.markerRows = rowsToProjectFormat(sparseCore);
    result.extendedCdc = sim.extendedCdc;
    result.ok = true;
    return result;
}

QVector<double> EisEngine::logFrequencies(double minHz, double maxHz, int numPerDecade)
{
    QVector<double> out;
    if (minHz <= 0 || maxHz <= 0 || minHz == maxHz || numPerDecade < 1)
        return out;
    const double logMin = std::log10(minHz);
    const double logMax = std::log10(maxHz);
    const int decades = std::max(1, static_cast<int>(std::ceil(logMax - logMin)));
    const int count = decades * numPerDecade + 1;
    out.reserve(count);
    for (int i = 0; i < count; ++i) {
        const double t = static_cast<double>(i) / static_cast<double>(count - 1);
        out.append(std::pow(10.0, logMin + t * (logMax - logMin)));
    }
    return out;
}

void EisEngine::randlesImpedance(const QVector<double> &freq, double rs, double rct, double c,
                                 QVector<double> *reOut, QVector<double> *imOut)
{
    reOut->resize(freq.size());
    imOut->resize(freq.size());
    for (int i = 0; i < freq.size(); ++i) {
        const double w = 2.0 * M_PI * freq[i];
        const double denom = 1.0 + std::pow(w * rct * c, 2);
        const double zRe = rs + rct / denom;
        const double zIm = -(w * rct * rct * c) / denom;
        (*reOut)[i] = zRe;
        (*imOut)[i] = zIm;
    }
}

bool EisEngine::validateCdc(const QString &cdc, QString *errorOut)
{
    return EisCircuitValidator::validate(cdc, errorOut);
}

namespace {

bool appendSpectrumRow(const QVariantMap &row, QVector<double> *f, QVector<double> *re,
                       QVector<double> *im)
{
    if (!row.contains(QStringLiteral("freq")))
        return false;
    f->append(row.value(QStringLiteral("freq")).toDouble());
    re->append(row.value(QStringLiteral("re")).toDouble());
    const double imag = row.contains(QStringLiteral("im"))
                                ? row.value(QStringLiteral("im")).toDouble()
                                : -row.value(QStringLiteral("negIm")).toDouble();
    im->append(imag);
    return true;
}

bool spectrumArraysFromSimulation(const QVariantMap &sim, QVector<double> *f, QVector<double> *re,
                                  QVector<double> *im, QString *errorOut)
{
    const QVariantList fList = sim.value(QStringLiteral("frequencies")).toList();
    const QVariantList reList = sim.value(QStringLiteral("real_impedances")).toList();
    const QVariantList imList = sim.value(QStringLiteral("imaginary_impedances")).toList();
    if (!fList.isEmpty() && fList.size() == reList.size() && fList.size() == imList.size()) {
        for (int i = 0; i < fList.size(); ++i) {
            f->append(fList.at(i).toDouble());
            re->append(reList.at(i).toDouble());
            im->append(imList.at(i).toDouble());
        }
        return !f->isEmpty();
    }

    const QVariantList markers = sim.value(QStringLiteral("marker_rows")).toList();
    if (!markers.isEmpty()) {
        for (const QVariant &v : markers) {
            if (!appendSpectrumRow(v.toMap(), f, re, im))
                return false;
        }
        return !f->isEmpty();
    }

    const EisSimulationPlotRows plot = EisEngine::computeSimulationPlotRows(sim, errorOut);
    if (!plot.ok || plot.markerRows.isEmpty())
        return false;
    for (const QVariant &v : plot.markerRows) {
        if (!appendSpectrumRow(v.toMap(), f, re, im))
            return false;
    }
    return !f->isEmpty();
}

QString simulationDataSetLabel(const QVariantMap &sim)
{
    const QVariantMap settings = sim.value(QStringLiteral("settings")).toMap();
    QString cdc = settings.value(QStringLiteral("basic_cdc")).toString().trimmed();
    if (cdc.isEmpty())
        cdc = settings.value(QStringLiteral("cdc")).toString().trimmed();
    if (cdc.isEmpty())
        cdc = sim.value(QStringLiteral("cdc")).toString().trimmed();
    if (cdc.startsWith(QLatin1Char('[')) && cdc.endsWith(QLatin1Char(']')))
        cdc = cdc.mid(1, cdc.size() - 2);

    const qint64 ts = sim.value(QStringLiteral("timestamp")).toLongLong();
    const QString tsStr = ts > 0
                                  ? QDateTime::fromSecsSinceEpoch(ts).toString(
                                        QStringLiteral("yyyy-MM-dd hh:mm:ss"))
                                  : sim.value(QStringLiteral("timestamp")).toString();

    if (!cdc.isEmpty() && !tsStr.isEmpty())
        return cdc + QStringLiteral(" (") + tsStr + QLatin1Char(')');
    if (!cdc.isEmpty())
        return cdc;
    return QStringLiteral("Simulation");
}

void applyImpedanceNoise(QVector<double> *re, QVector<double> *im, double noisePct,
                         std::mt19937 *rng)
{
    noisePct = std::max(0.0, noisePct);
    if (noisePct <= 0.0 || !re || !im || re->size() != im->size())
        return;

    for (int i = 0; i < re->size(); ++i) {
        const double mod = std::hypot(re->at(i), im->at(i));
        const double sd = noisePct / 100.0 * mod;
        if (sd <= 0.0)
            continue;
        std::normal_distribution<double> dist(0.0, sd);
        (*re)[i] += dist(*rng);
        (*im)[i] += dist(*rng);
    }
}

} // namespace

EisDataSet EisEngine::dataSetFromSimulation(const QVariantMap &simulation, double noisePct,
                                            QString *errorOut, quint32 noiseSeed)
{
    QVector<double> f, re, im;
    if (!spectrumArraysFromSimulation(simulation, &f, &re, &im, errorOut)) {
        if (errorOut && errorOut->isEmpty())
            *errorOut = QStringLiteral("Simulation has no spectrum data");
        return {};
    }

    noisePct = std::max(0.0, std::min(100.0, noisePct));
    if (noisePct > 0.0) {
        std::mt19937 gen(noiseSeed != 0 ? noiseSeed : std::random_device{}());
        applyImpedanceNoise(&re, &im, noisePct, &gen);
    }

    return EisDataSet::fromSpectrumArrays(f, re, im, simulationDataSetLabel(simulation));
}

QVariantMap EisEngine::simulateSpectrum(const EisSimulationSettingsDto &settings, QString *errorOut)
{
    if (!validateCdc(settings.cdc, errorOut))
        return {};
    if (settings.minFrequencyHz == settings.maxFrequencyHz) {
        if (errorOut)
            *errorOut = QStringLiteral("min and max frequency must differ");
        return {};
    }

    QVariantMap settingsMap;
    settingsMap.insert(QStringLiteral("cdc"), settings.cdc);
    settingsMap.insert(QStringLiteral("min_frequency"), settings.minFrequencyHz);
    settingsMap.insert(QStringLiteral("max_frequency"), settings.maxFrequencyHz);
    settingsMap.insert(QStringLiteral("num_per_decade"), settings.numPerDecade);

    QVariantMap probe;
    probe.insert(QStringLiteral("cdc"), settings.cdc);
    probe.insert(QStringLiteral("settings"), settingsMap);

    const auto params = EisImpedanceCore::circuitParameters(settings.cdc);
    if (!params.ok) {
        if (errorOut)
            *errorOut = params.error.isEmpty() ? QStringLiteral("Invalid circuit parameters")
                                               : params.error;
        return {};
    }

    const EisSimulationPlotRows plotRows = computeSimulationPlotRows(probe, errorOut);
    if (!plotRows.ok)
        return {};

    QVariantList fList, reList, imList;
    fList.reserve(plotRows.markerRows.size());
    reList.reserve(plotRows.markerRows.size());
    imList.reserve(plotRows.markerRows.size());
    for (const QVariant &v : plotRows.markerRows) {
        const QVariantMap row = v.toMap();
        fList.append(row.value(QStringLiteral("freq")));
        reList.append(row.value(QStringLiteral("re")));
        const double im = row.contains(QStringLiteral("im"))
                              ? row.value(QStringLiteral("im")).toDouble()
                              : -row.value(QStringLiteral("negIm")).toDouble();
        imList.append(im);
    }

    QVariantMap result;
    result.insert(QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    result.insert(QStringLiteral("timestamp"), QDateTime::currentSecsSinceEpoch());
    result.insert(QStringLiteral("cdc"), settings.cdc);
    if (!plotRows.extendedCdc.isEmpty())
        result.insert(QStringLiteral("extended_cdc"), plotRows.extendedCdc);
    result.insert(QStringLiteral("settings"), settingsMap);
    result.insert(QStringLiteral("parameter_rows"), params.parameters);
    result.insert(QStringLiteral("parameters"), parametersMapFromRows(params.parameters));
    result.insert(QStringLiteral("frequencies"), fList);
    result.insert(QStringLiteral("real_impedances"), reList);
    result.insert(QStringLiteral("imaginary_impedances"), imList);
    result.insert(QStringLiteral("marker_rows"), plotRows.markerRows);
    result.insert(QStringLiteral("rows"), plotRows.lineRows);
    return result;
}

QVariantMap EisEngine::fitCircuit(const EisDataSet &data, const EisFitSettingsDto &settings,
                                   int numProcs, QString *errorOut)
{
    Q_UNUSED(numProcs)
    if (!data.isValid()) {
        if (errorOut)
            *errorOut = QStringLiteral("Invalid data set");
        return {};
    }
    if (data.pointCount(true) == 0) {
        if (errorOut)
            *errorOut = QStringLiteral("No unmasked data points to fit");
        return {};
    }
    if (!validateCdc(settings.cdc, errorOut))
        return {};

    // Never disguise a failed circuit fit as a hard-coded Randles result.
    return EisCeresFitter::fit(data, settings, errorOut);

#if 0 // Obsolete fallback retained temporarily for source history only.
    QVector<double> freq, zRe, zIm;
    for (int i = 0; i < data.frequencies.size(); ++i) {
        if (data.mask.value(i, false))
            continue;
        freq.append(data.frequencies[i]);
        zRe.append(data.realImpedances[i]);
        zIm.append(data.imagImpedances[i]);
    }

    double rs = zRe.isEmpty() ? 100.0 : zRe.first();
    double rct = 0;
    for (double v : zRe)
        rct = std::max(rct, v);
    rct = std::max(1.0, rct - rs);
    double c = 1e-5;
    if (freq.size() > 2) {
        int peak = 0;
        double minIm = zIm[0];
        for (int i = 1; i < zIm.size(); ++i) {
            if (zIm[i] < minIm) {
                minIm = zIm[i];
                peak = i;
            }
        }
        const double wPeak = 2.0 * M_PI * freq[peak];
        if (wPeak > 0 && rct > 0)
            c = 1.0 / (wPeak * rct);
    }

    rs = parseCdcScalar(settings.cdc, QStringLiteral("(?:Rs|R_?s)\\s*[=:]?\\s*([0-9.eE+-]+)"), rs);
    rct = parseCdcScalar(settings.cdc, QStringLiteral("(?:Rct|R_?ct)\\s*[=:]?\\s*([0-9.eE+-]+)"), rct);
    c = parseCdcScalar(settings.cdc, QStringLiteral("(?:CPE-?T|C)\\s*[=:]?\\s*([0-9.eE+-]+)"), c);

    QVector<double> fitRe, fitIm;
    randlesImpedance(freq, rs, rct, c, &fitRe, &fitIm);

    double chi2 = 0;
    for (int i = 0; i < freq.size(); ++i) {
        const double dr = fitRe[i] - zRe[i];
        const double di = fitIm[i] - zIm[i];
        chi2 += dr * dr + di * di;
    }
    const int ndata = freq.size() * 2;
    const int nfree = std::max(1, ndata - 3);

    QVariantMap result;
    result.insert(QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    result.insert(QStringLiteral("timestamp"), QDateTime::currentSecsSinceEpoch());
    result.insert(QStringLiteral("cdc"), settings.cdc);
    result.insert(QStringLiteral("pseudo_chisqr"), chi2 / ndata);
    result.insert(QStringLiteral("chisqr"), chi2);
    result.insert(QStringLiteral("red_chisqr"), chi2 / nfree);
    result.insert(QStringLiteral("aic"), ndata * std::log(chi2 / ndata + 1e-12) + 2 * 3);
    result.insert(QStringLiteral("bic"), ndata * std::log(chi2 / ndata + 1e-12) + 3 * std::log(ndata));
    result.insert(QStringLiteral("ndata"), ndata);
    result.insert(QStringLiteral("nfree"), nfree);
    result.insert(QStringLiteral("nfev"), 28);
    result.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    result.insert(QStringLiteral("weight"), fitWeightToString(settings.weight));

    QVariantMap settingsMap;
    settingsMap.insert(QStringLiteral("cdc"), settings.cdc);
    settingsMap.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    settingsMap.insert(QStringLiteral("weight"), fitWeightToString(settings.weight));
    settingsMap.insert(QStringLiteral("max_nfev"), settings.maxNfev);
    settingsMap.insert(QStringLiteral("timeout"), settings.timeoutSec);
    result.insert(QStringLiteral("settings"), settingsMap);

    QVariantMap parameters;
    auto addParam = [&](const QString &elem, const QString &sym, double val, const QString &unit) {
        QVariantMap p;
        p.insert(QStringLiteral("value"), val);
        p.insert(QStringLiteral("stderr"), val * 0.01);
        p.insert(QStringLiteral("fixed"), false);
        p.insert(QStringLiteral("unit"), unit);
        QVariantMap elemMap = parameters.value(elem).toMap();
        elemMap.insert(sym, p);
        parameters.insert(elem, elemMap);
    };
    addParam(QStringLiteral("R_s"), QStringLiteral("R"), rs, QStringLiteral("Ω"));
    addParam(QStringLiteral("R_ct"), QStringLiteral("R"), rct, QStringLiteral("Ω"));
    addParam(QStringLiteral("CPE"), QStringLiteral("T"), c, QStringLiteral("F·s^(α-1)"));
    addParam(QStringLiteral("CPE"), QStringLiteral("P"), 0.87, {});
    result.insert(QStringLiteral("parameters"), parameters);

    QVariantList fList, reList, imList, rows;
    for (int i = 0; i < freq.size(); ++i) {
        fList.append(freq[i]);
        reList.append(fitRe[i]);
        imList.append(fitIm[i]);
        rows.append(spectrumRowToVariantMap(i, freq[i], fitRe[i], fitIm[i], false));
    }
    result.insert(QStringLiteral("frequencies"), fList);
    result.insert(QStringLiteral("real_impedances"), reList);
    result.insert(QStringLiteral("imaginary_impedances"), imList);
    result.insert(QStringLiteral("rows"), rows);
    result.insert(QStringLiteral("statisticsText"),
                  QStringLiteral("χ² = %1    RMSE = %2 Ω    迭代次数 = 28")
                      .arg(chi2 / ndata, 0, 'e', 2)
                      .arg(std::sqrt(chi2 / ndata), 0, 'f', 2));
    return result;
#endif
}

} // namespace Ms
