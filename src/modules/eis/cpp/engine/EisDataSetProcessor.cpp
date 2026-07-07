#include "EisDataSetProcessor.h"

#include "EisImpedanceCore.h"

#include <QUuid>

#include <algorithm>
#include <cmath>
#include <complex>
#include <utility>
#include <vector>

namespace Ms {
namespace {

using Complex = std::complex<double>;

Complex impedanceAt(const EisDataSet &ds, int i)
{
    return Complex(ds.realImpedances[i], ds.imagImpedances[i]);
}

void setImpedanceAt(EisDataSet &ds, int i, Complex z)
{
    ds.realImpedances[i] = z.real();
    ds.imagImpedances[i] = z.imag();
}

QVector<int> includedIndices(const EisDataSet &ds)
{
    QVector<int> out;
    out.reserve(ds.frequencies.size());
    for (int i = 0; i < ds.frequencies.size(); ++i) {
        if (!ds.mask.value(i, false))
            out.append(i);
    }
    return out;
}

QVector<double> lowess(const QVector<double> &x, const QVector<double> &y, double frac, int iterations)
{
    const int n = x.size();
    if (n == 0)
        return {};
    if (n == 1)
        return y;

    const int window = std::max(2, static_cast<int>(std::ceil(frac * n)));
    QVector<double> weights(n, 1.0);

    QVector<double> fitted = y;
    for (int iter = 0; iter < std::max(1, iterations); ++iter) {
        QVector<double> next(n);
        for (int i = 0; i < n; ++i) {
            struct Pair {
                double dist;
                int idx;
            };
            std::vector<Pair> dists;
            dists.reserve(static_cast<size_t>(n));
            for (int j = 0; j < n; ++j)
                dists.push_back({std::abs(x[j] - x[i]), j});
            std::sort(dists.begin(), dists.end(),
                      [](const Pair &a, const Pair &b) { return a.dist < b.dist; });

            const int k = std::min(window, n);
            const double maxDist = dists[static_cast<size_t>(k - 1)].dist;
            const double denom = maxDist > 0 ? maxDist : 1.0;

            double sw = 0, sx = 0, sy = 0, sxx = 0, sxy = 0;
            for (int t = 0; t < k; ++t) {
                const int j = dists[static_cast<size_t>(t)].idx;
                const double u = dists[static_cast<size_t>(t)].dist / denom;
                const double w = weights[j] * std::pow(1.0 - u * u * u, 3.0);
                if (w <= 0)
                    continue;
                sw += w;
                sx += w * x[j];
                sy += w * y[j];
                sxx += w * x[j] * x[j];
                sxy += w * x[j] * y[j];
            }
            if (sw < 1e-30) {
                next[i] = y[i];
                continue;
            }
            const double mx = sx / sw;
            const double my = sy / sw;
            const double vx = sxx / sw - mx * mx;
            double slope = 0;
            if (std::abs(vx) > 1e-30)
                slope = (sxy / sw - mx * my) / vx;
            next[i] = my - slope * mx + slope * x[i];
        }

        if (iter + 1 < iterations) {
            QVector<double> residuals(n);
            for (int i = 0; i < n; ++i)
                residuals[i] = std::abs(y[i] - next[i]);
            const auto mid = residuals.begin() + n / 2;
            std::nth_element(residuals.begin(), mid, residuals.end());
            const double med = residuals[n / 2];
            const double scale = med > 1e-30 ? 6.0 * med : 1.0;
            for (int i = 0; i < n; ++i) {
                const double r = std::abs(y[i] - next[i]) / scale;
                weights[i] = r >= 1.0 ? 0.0 : std::pow(1.0 - r * r, 2.0);
            }
        }
        fitted = next;
    }
    return fitted;
}

double linearInterp(const QVector<double> &x, const QVector<double> &y, double xq)
{
    if (x.isEmpty())
        return 0;
    if (xq <= x.first())
        return y.first();
    if (xq >= x.last())
        return y.last();
    for (int i = 1; i < x.size(); ++i) {
        if (xq <= x[i]) {
            const double t = (xq - x[i - 1]) / (x[i] - x[i - 1]);
            return y[i - 1] + t * (y[i] - y[i - 1]);
        }
    }
    return y.last();
}

QVector<double> resampleCurve(const QVector<double> &xSrc, const QVector<double> &ySrc,
                              const QVector<double> &xDst)
{
    QVector<double> xAsc = xSrc;
    QVector<double> yAsc = ySrc;
    std::vector<std::pair<double, double>> pairs;
    for (int i = 0; i < xSrc.size(); ++i)
        pairs.emplace_back(xSrc[i], ySrc[i]);
    std::sort(pairs.begin(), pairs.end());
    xAsc.clear();
    yAsc.clear();
    for (const auto &p : pairs) {
        xAsc.append(p.first);
        yAsc.append(p.second);
    }

    QVector<double> out;
    out.reserve(xDst.size());
    for (double xq : xDst)
        out.append(linearInterp(xAsc, yAsc, xq));
    return out;
}

QVector<Complex> smoothedImpedanceCurve(const EisDataSet &ds,
                                          const EisDataSetProcessor::InterpolateOptions &opts)
{
    const QVector<int> inc = includedIndices(ds);
    if (inc.size() < 2)
        return {};

    QVector<double> logF;
    logF.reserve(inc.size());
    for (int idx : inc)
        logF.append(std::log10(std::max(ds.frequencies[idx], 1e-30)));

    const double frac = std::min(1.0, std::max(2.0 / inc.size(), static_cast<double>(opts.numPoints) / inc.size()));

    QVector<Complex> smoothAtIncluded;
    smoothAtIncluded.reserve(inc.size());

    if (opts.polar) {
        QVector<double> modV, phaseV;
        for (int idx : inc) {
            const Complex z = impedanceAt(ds, idx);
            modV.append(std::abs(z));
            phaseV.append(std::arg(z));
        }
        const QVector<double> modSm = lowess(logF, modV, frac, opts.numIterations);
        const QVector<double> phaseSm = lowess(logF, phaseV, frac, opts.numIterations);
        const QVector<double> modInterp = resampleCurve(logF, modSm, logF);
        const QVector<double> phaseInterp = resampleCurve(logF, phaseSm, logF);
        for (int i = 0; i < inc.size(); ++i)
            smoothAtIncluded.append(std::polar(std::max(modInterp[i], 0.0), phaseInterp[i]));
    } else {
        QVector<double> reV, imV;
        for (int idx : inc) {
            const Complex z = impedanceAt(ds, idx);
            reV.append(z.real());
            imV.append(z.imag());
        }
        const QVector<double> reSm = lowess(logF, reV, frac, opts.numIterations);
        const QVector<double> imSm = lowess(logF, imV, frac, opts.numIterations);
        const QVector<double> reInterp = resampleCurve(logF, reSm, logF);
        const QVector<double> imInterp = resampleCurve(logF, imSm, logF);
        for (int i = 0; i < inc.size(); ++i)
            smoothAtIncluded.append(Complex(reInterp[i], imInterp[i]));
    }

    QHash<int, Complex> byIndex;
    for (int i = 0; i < inc.size(); ++i)
        byIndex.insert(inc[i], smoothAtIncluded[i]);

    QVector<Complex> full;
    full.resize(ds.frequencies.size());
    for (int i = 0; i < ds.frequencies.size(); ++i)
        full[i] = byIndex.value(i, impedanceAt(ds, i));
    return full;
}

EisDataSetProcessor::ProcessResult failResult(const QString &msg)
{
    EisDataSetProcessor::ProcessResult r;
    r.error = msg;
    return r;
}

bool resolveImpedanceSpec(const EisDataSetProcessor::ImpedanceSpec &spec, const EisDataSet &source,
                          QVector<Complex> *outZ, QString *errorOut)
{
    const int n = source.frequencies.size();
    outZ->resize(n);

    if (spec.mode == EisDataSetProcessor::ImpedanceMode::Constant) {
        const Complex zConst(spec.constantRe, -spec.constantNegIm);
        outZ->fill(zConst);
        return true;
    }

    if (spec.mode == EisDataSetProcessor::ImpedanceMode::DataSet) {
        if (!EisDataSetProcessor::frequenciesMatch(source.frequencies, spec.referenceDataSet.frequencies)) {
            if (errorOut)
                *errorOut = QStringLiteral("Reference data set frequencies do not match");
            return false;
        }
        for (int i = 0; i < n; ++i)
            (*outZ)[i] = impedanceAt(spec.referenceDataSet, i);
        return true;
    }

    QString cdc = spec.cdc.trimmed();
    QVariantList params = spec.parameters;
    if (spec.mode == EisDataSetProcessor::ImpedanceMode::Fit) {
        const QVariantMap settings = spec.fitResult.value(QStringLiteral("settings")).toMap();
        cdc = settings.value(QStringLiteral("basic_cdc")).toString().trimmed();
        if (cdc.isEmpty())
            cdc = settings.value(QStringLiteral("cdc")).toString().trimmed();
        if (cdc.startsWith(QLatin1Char('[')) && cdc.endsWith(QLatin1Char(']')))
            cdc = cdc.mid(1, cdc.size() - 2);
        params = spec.fitResult.value(QStringLiteral("parameters")).toList();
        if (params.isEmpty())
            params = spec.fitResult.value(QStringLiteral("parameter_rows")).toList();
    }

    if (cdc.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Circuit CDC is empty");
        return false;
    }

    if (params.isEmpty()) {
        const auto cp = EisImpedanceCore::circuitParameters(cdc);
        if (!cp.ok) {
            if (errorOut)
                *errorOut = cp.error;
            return false;
        }
        params = cp.parameters;
    }

    const auto sim = EisImpedanceCore::simulate(cdc, params, source.frequencies, 1);
    if (!sim.ok) {
        if (errorOut)
            *errorOut = sim.error;
        return false;
    }

    if (sim.markerRows.size() != n) {
        if (errorOut)
            *errorOut = QStringLiteral("Circuit impedance count mismatch");
        return false;
    }

    for (int i = 0; i < n; ++i) {
        const QVariantMap row = sim.markerRows[i].toMap();
        (*outZ)[i] = Complex(row.value(QStringLiteral("re")).toDouble(),
                               -row.value(QStringLiteral("negIm")).toDouble());
    }
    return true;
}

EisDataSet cloneWithLabel(const EisDataSet &src, const QString &labelSuffix)
{
    EisDataSet out = src;
    out.uuid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    out.label = src.label + labelSuffix;
    out.path.clear();
    out.mask.clear();
    return out;
}

} // namespace

bool EisDataSetProcessor::frequenciesMatch(const QVector<double> &a, const QVector<double> &b,
                                           double rtol)
{
    if (a.size() != b.size())
        return false;
    for (int i = 0; i < a.size(); ++i) {
        const double scale = std::max({1.0, std::abs(a[i]), std::abs(b[i])});
        if (std::abs(a[i] - b[i]) > rtol * scale)
            return false;
    }
    return true;
}

EisDataSetProcessor::ProcessResult EisDataSetProcessor::average(const QVector<EisDataSet> &sources,
                                                                const QString &label)
{
    if (sources.size() < 2)
        return failResult(QStringLiteral("Select at least two data sets"));

    const EisDataSet &ref = sources.first();
    for (int i = 1; i < sources.size(); ++i) {
        if (!frequenciesMatch(ref.frequencies, sources[i].frequencies))
            return failResult(QStringLiteral("Selected data sets do not share the same frequencies"));
    }

    EisDataSet out;
    out.uuid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    out.label = label.trimmed().isEmpty() ? QStringLiteral("Average") : label.trimmed();
    out.frequencies = ref.frequencies;
    out.realImpedances.resize(ref.frequencies.size());
    out.imagImpedances.resize(ref.frequencies.size());

    for (int p = 0; p < ref.frequencies.size(); ++p) {
        Complex sum(0, 0);
        for (const EisDataSet &ds : sources)
            sum += impedanceAt(ds, p);
        sum /= static_cast<double>(sources.size());
        out.realImpedances[p] = sum.real();
        out.imagImpedances[p] = sum.imag();
    }

    ProcessResult r;
    r.ok = true;
    r.dataSet = out;
    return r;
}

EisDataSetProcessor::ProcessResult EisDataSetProcessor::copyMask(const EisDataSet &target,
                                                                 const EisDataSet &source)
{
    if (target.frequencies.size() != source.frequencies.size())
        return failResult(QStringLiteral("Mask source must have the same number of points"));

    EisDataSet out = target;
    out.mask = source.mask;
    ProcessResult r;
    r.ok = true;
    r.dataSet = out;
    return r;
}

QHash<int, bool> EisDataSetProcessor::toggleMaskRange(const EisDataSet &source, int fromIndex,
                                                      int toIndex, bool excludeAll,
                                                      bool includeAll)
{
    QHash<int, bool> mask = source.mask;
    if (includeAll) {
        mask.clear();
        return mask;
    }
    if (excludeAll) {
        for (int i = 0; i < source.frequencies.size(); ++i)
            mask.insert(i, true);
        return mask;
    }

    if (fromIndex < 0 || toIndex < 0 || fromIndex >= source.frequencies.size()
        || toIndex >= source.frequencies.size())
        return mask;

    const int lo = std::min(fromIndex, toIndex);
    const int hi = std::max(fromIndex, toIndex);
    for (int i = lo; i <= hi; ++i) {
        if (mask.value(i, false))
            mask.remove(i);
        else
            mask.insert(i, true);
    }
    return mask;
}

EisDataSetProcessor::ProcessResult
EisDataSetProcessor::interpolate(const EisDataSet &source, const InterpolateOptions &opts)
{
    const QVector<Complex> smooth = smoothedImpedanceCurve(source, opts);
    if (smooth.isEmpty())
        return failResult(QStringLiteral("Not enough included points to interpolate"));

    EisDataSet out = cloneWithLabel(source, QStringLiteral(" - interpolated"));
    bool changed = false;

    for (int i = 0; i < out.frequencies.size(); ++i) {
        Complex z = impedanceAt(source, i);
        if (opts.manualOverrides.contains(i)) {
            const auto pair = opts.manualOverrides[i];
            z = Complex(pair.first, pair.second);
            changed = true;
        } else if (opts.replaceWithSmoothed.value(i, false)) {
            z = smooth[i];
            changed = true;
        }
        setImpedanceAt(out, i, z);
    }

    if (!changed)
        return failResult(QStringLiteral("No points were modified"));

    ProcessResult r;
    r.ok = true;
    r.dataSet = out;
    return r;
}

EisDataSetProcessor::ProcessResult
EisDataSetProcessor::addParallelImpedance(const EisDataSet &source, const ImpedanceSpec &spec)
{
    QVector<Complex> zPar;
    QString err;
    if (!resolveImpedanceSpec(spec, source, &zPar, &err))
        return failResult(err);

    EisDataSet out = cloneWithLabel(source, QStringLiteral(" - added parallel impedance"));
    for (int i = 0; i < out.frequencies.size(); ++i) {
        const Complex z = impedanceAt(source, i);
        Complex zOut = z;
        if (std::abs(z) > 1e-30 && std::abs(zPar[i]) > 1e-30)
            zOut = 1.0 / (1.0 / z + 1.0 / zPar[i]);
        setImpedanceAt(out, i, zOut);
    }

    ProcessResult r;
    r.ok = true;
    r.dataSet = out;
    return r;
}

EisDataSetProcessor::ProcessResult
EisDataSetProcessor::subtractImpedance(const EisDataSet &source, const ImpedanceSpec &spec)
{
    QVector<Complex> zSub;
    QString err;
    if (!resolveImpedanceSpec(spec, source, &zSub, &err))
        return failResult(err);

    EisDataSet out = cloneWithLabel(source, QStringLiteral(" - subtracted"));
    for (int i = 0; i < out.frequencies.size(); ++i)
        setImpedanceAt(out, i, impedanceAt(source, i) - zSub[i]);

    ProcessResult r;
    r.ok = true;
    r.dataSet = out;
    return r;
}

QVariantList EisDataSetProcessor::rowsFromDataSet(const EisDataSet &ds, bool includeMasked)
{
    QVariantList rows;
    for (int i = 0; i < ds.frequencies.size(); ++i) {
        const bool hidden = ds.mask.value(i, false);
        if (!includeMasked && hidden)
            continue;
        rows.append(spectrumRowToVariantMap(i, ds.frequencies[i], ds.realImpedances[i],
                                            ds.imagImpedances[i], hidden));
    }
    return rows;
}

QVariantList EisDataSetProcessor::previewAverageCurve(const QVector<EisDataSet> &sources)
{
    if (sources.size() < 2)
        return {};
    const auto avg = average(sources, QStringLiteral("Average"));
    if (!avg.ok)
        return {};
    return rowsFromDataSet(avg.dataSet, true);
}

} // namespace Ms
