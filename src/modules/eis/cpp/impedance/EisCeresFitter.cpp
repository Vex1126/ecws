#include "EisCeresFitter.h"

#include "EisImpedanceCore.h"
#include "EisImpedanceCoreInternal.h"
#include "EisTypes.h"

#include <QDateTime>
#include <QElapsedTimer>
#include <QUuid>

#include <algorithm>
#include <cmath>
#include <limits>

namespace Ms {
namespace {

using namespace EisImpDetail;

constexpr double kTiny = 1e-24;
constexpr double kHugeBound = 1e250;

struct FitVariable {
    int rowIndex = -1;
    double lower = 0.0;
    double upper = 0.0;
    bool hasLower = false;
    bool hasUpper = false;
};

struct ModelContext {
    EisCdcAst root;
    QVector<ElementInstance> baseInstances;
    QVector<double> frequencies;
    QVector<double> dataRe;
    QVector<double> dataIm;

    bool evaluate(const QVariantList &parameterRows, QVector<double> *modelRe,
                  QVector<double> *modelIm, QVector<ElementInstance> *fittedInstances = nullptr) const
    {
        QVector<ElementInstance> instances = baseInstances;
        applyParameterOverrides(&instances, parameterRows);
        modelRe->clear();
        modelIm->clear();
        modelRe->reserve(frequencies.size());
        modelIm->reserve(frequencies.size());
        for (double frequency : frequencies) {
            EvalContext eval(instances);
            eval.setOmega(2.0 * M_PI * frequency);
            const Complex z = eval.eval(root);
            if (!std::isfinite(z.real()) || !std::isfinite(z.imag())
                || std::abs(z.real()) > 1e250 || std::abs(z.imag()) > 1e250) {
                return false;
            }
            modelRe->append(z.real());
            modelIm->append(z.imag());
        }
        if (fittedInstances)
            *fittedInstances = instances;
        return true;
    }
};

struct FitRun {
    bool ok = false;
    QString error;
    EisFitWeight weight = EisFitWeight::Unity;
    QVariantList parameterRows;
    QVector<double> modelRe;
    QVector<double> modelIm;
    QVector<double> stderrValues;
    QVector<ElementInstance> fittedInstances;
    double chisqr = std::numeric_limits<double>::infinity();
    double pseudoChisqr = std::numeric_limits<double>::infinity();
    int nfev = 0;
};

double toInternal(double value, const FitVariable &v)
{
    if (v.hasLower && v.hasUpper) {
        const double span = std::max(v.upper - v.lower, kTiny);
        const double t = std::clamp((value - v.lower) / span, 1e-12, 1.0 - 1e-12);
        return std::log(t / (1.0 - t));
    }
    if (v.hasLower)
        return std::log(std::max(value - v.lower, 1e-18));
    if (v.hasUpper)
        return std::log(std::max(v.upper - value, 1e-18));
    return value;
}

double fromInternal(double internal, const FitVariable &v)
{
    internal = std::clamp(internal, -60.0, 60.0);
    if (v.hasLower && v.hasUpper) {
        const double s = internal >= 0.0
            ? 1.0 / (1.0 + std::exp(-internal))
            : std::exp(internal) / (1.0 + std::exp(internal));
        return v.lower + (v.upper - v.lower) * s;
    }
    if (v.hasLower)
        return v.lower + std::exp(internal);
    if (v.hasUpper)
        return v.upper - std::exp(internal);
    return internal;
}

double valueDerivative(double internal, const FitVariable &v)
{
    internal = std::clamp(internal, -60.0, 60.0);
    if (v.hasLower && v.hasUpper) {
        const double s = internal >= 0.0
            ? 1.0 / (1.0 + std::exp(-internal))
            : std::exp(internal) / (1.0 + std::exp(internal));
        return (v.upper - v.lower) * s * (1.0 - s);
    }
    if (v.hasLower)
        return std::exp(internal);
    if (v.hasUpper)
        return -std::exp(internal);
    return 1.0;
}

void updateRowsFromInternal(const QVector<double> &x, const QVector<FitVariable> &variables,
                            QVariantList *rows)
{
    for (int i = 0; i < variables.size(); ++i) {
        const FitVariable &variable = variables.at(i);
        QVariantMap row = rows->at(variable.rowIndex).toMap();
        row.insert(QStringLiteral("value"), fromInternal(x.at(i), variable));
        (*rows)[variable.rowIndex] = row;
    }
}

// pyimpspec/DearEIS weight functions (fitting.py). Proportional and Modulus use Z_fit;
// Boukamp (eq. 13) uses Z_exp. Linear scales s satisfy cost += (s*ΔRe)² + (s*ΔIm)².
void residualScale(EisFitWeight weight, double fitRe, double fitIm, double dataRe,
                   double dataIm, double *scaleRe, double *scaleIm)
{
    const double fitModulus = std::max(std::hypot(fitRe, fitIm), 1e-12);
    const double dataModulus2 = std::max(dataRe * dataRe + dataIm * dataIm, kTiny);
    switch (weight) {
    case EisFitWeight::Proportional:
        *scaleRe = 1.0 / std::max(std::abs(fitRe), 1e-12);
        *scaleIm = 1.0 / std::max(std::abs(fitIm), 1e-12);
        break;
    case EisFitWeight::Modulus: {
        const double scale = 1.0 / std::sqrt(fitModulus);
        *scaleRe = scale;
        *scaleIm = scale;
        break;
    }
    case EisFitWeight::Boukamp: {
        const double scale = 1.0 / std::sqrt(dataModulus2);
        *scaleRe = scale;
        *scaleIm = scale;
        break;
    }
    case EisFitWeight::Unity:
    case EisFitWeight::Auto:
    default:
        *scaleRe = 1.0;
        *scaleIm = 1.0;
        break;
    }
}

bool residualsFor(const ModelContext &ctx, const QVariantList &rows, EisFitWeight weight,
                  QVector<double> *residuals, QVector<double> *modelRe = nullptr,
                  QVector<double> *modelIm = nullptr)
{
    QVector<double> re;
    QVector<double> im;
    if (!ctx.evaluate(rows, &re, &im))
        return false;
    residuals->resize(2 * ctx.frequencies.size());
    for (int i = 0; i < ctx.frequencies.size(); ++i) {
        double scaleRe = 1.0;
        double scaleIm = 1.0;
        residualScale(weight, re.at(i), im.at(i), ctx.dataRe.at(i), ctx.dataIm.at(i),
                        &scaleRe, &scaleIm);
        (*residuals)[2 * i] = scaleRe * (re.at(i) - ctx.dataRe.at(i));
        (*residuals)[2 * i + 1] = scaleIm * (im.at(i) - ctx.dataIm.at(i));
    }
    if (modelRe)
        *modelRe = re;
    if (modelIm)
        *modelIm = im;
    return true;
}

double squaredNorm(const QVector<double> &values)
{
    double sum = 0.0;
    for (double value : values)
        sum += value * value;
    return sum;
}

bool solveLinearSystem(QVector<QVector<double>> matrix, QVector<double> rhs,
                       QVector<double> *solution)
{
    const int n = rhs.size();
    for (int col = 0; col < n; ++col) {
        int pivot = col;
        for (int row = col + 1; row < n; ++row) {
            if (std::abs(matrix[row][col]) > std::abs(matrix[pivot][col]))
                pivot = row;
        }
        if (std::abs(matrix[pivot][col]) < 1e-18)
            return false;
        if (pivot != col) {
            matrix.swapItemsAt(pivot, col);
            std::swap(rhs[pivot], rhs[col]);
        }
        const double diagonal = matrix[col][col];
        for (int j = col; j < n; ++j)
            matrix[col][j] /= diagonal;
        rhs[col] /= diagonal;
        for (int row = 0; row < n; ++row) {
            if (row == col)
                continue;
            const double factor = matrix[row][col];
            if (factor == 0.0)
                continue;
            for (int j = col; j < n; ++j)
                matrix[row][j] -= factor * matrix[col][j];
            rhs[row] -= factor * rhs[col];
        }
    }
    *solution = rhs;
    return true;
}

QVector<QVector<double>> normalMatrix(const QVector<QVector<double>> &jacobian)
{
    if (jacobian.isEmpty())
        return {};
    const int rows = jacobian.size();
    const int cols = jacobian.first().size();
    QVector<QVector<double>> result(cols, QVector<double>(cols, 0.0));
    for (int r = 0; r < rows; ++r) {
        for (int i = 0; i < cols; ++i) {
            for (int j = i; j < cols; ++j)
                result[i][j] += jacobian[r][i] * jacobian[r][j];
        }
    }
    for (int i = 0; i < cols; ++i)
        for (int j = 0; j < i; ++j)
            result[i][j] = result[j][i];
    return result;
}

void seedParametersFromData(const ModelContext &ctx, QVariantList *rows, bool explicitValues)
{
    if (explicitValues || ctx.dataRe.isEmpty())
        return;
    const auto minmax = std::minmax_element(ctx.dataRe.cbegin(), ctx.dataRe.cend());
    const double seriesR = std::max(1e-9, *minmax.first);
    const double polarizationR = std::max(1e-9, *minmax.second - *minmax.first);
    int resistanceCount = 0;
    for (const QVariant &value : *rows) {
        const QVariantMap row = value.toMap();
        if (row.value(QStringLiteral("key")).toString() == QLatin1String("R"))
            ++resistanceCount;
    }
    int resistanceIndex = 0;
    int tauCount = 0;
    int qAdmittanceCount = 0;
    for (const QVariant &value : *rows) {
        const QVariantMap candidate = value.toMap();
        const QString key = candidate.value(QStringLiteral("key")).toString();
        if (key == QLatin1String("T") || key == QLatin1String("tau"))
            ++tauCount;
        if (key == QLatin1String("Y")
            && candidate.value(QStringLiteral("element")).toString().startsWith(QLatin1Char('Q')))
            ++qAdmittanceCount;
    }
    int tauIndex = 0;
    int qAdmittanceIndex = 0;
    int peak = 0;
    for (int i = 1; i < ctx.dataIm.size(); ++i) {
        if (ctx.dataIm.at(i) < ctx.dataIm.at(peak))
            peak = i;
    }
    const double peakFrequency = std::max(1e-12, ctx.frequencies.value(peak, 1.0));
    const double baseTau = 1.0 / (2.0 * M_PI * peakFrequency);

    for (int i = 0; i < rows->size(); ++i) {
        QVariantMap row = rows->at(i).toMap();
        if (row.value(QStringLiteral("fixed")).toBool())
            continue;
        const QString key = row.value(QStringLiteral("key")).toString();
        if (key == QLatin1String("R")) {
            const double value = resistanceIndex == 0
                ? seriesR
                : polarizationR / std::max(1, resistanceCount - 1);
            row.insert(QStringLiteral("value"), value);
            ++resistanceIndex;
        } else if (key == QLatin1String("T") || key == QLatin1String("tau")) {
            const double shift = tauIndex - 0.5 * (tauCount - 1);
            row.insert(QStringLiteral("value"), baseTau * std::pow(10.0, shift));
            ++tauIndex;
        } else if (key == QLatin1String("C")) {
            row.insert(QStringLiteral("value"),
                       1.0 / (2.0 * M_PI * peakFrequency * polarizationR));
        } else if (key == QLatin1String("Y")
                   && row.value(QStringLiteral("element")).toString().startsWith(QLatin1Char('Q'))) {
            const QString element = row.value(QStringLiteral("element")).toString();
            double exponent = 0.8;
            for (const QVariant &candidateValue : *rows) {
                const QVariantMap candidate = candidateValue.toMap();
                if (candidate.value(QStringLiteral("element")).toString() == element
                    && candidate.value(QStringLiteral("key")).toString() == QLatin1String("n")) {
                    exponent = candidate.value(QStringLiteral("value")).toDouble();
                    break;
                }
            }
            const double shift = qAdmittanceIndex - 0.5 * (qAdmittanceCount - 1);
            const double tau = baseTau * std::pow(10.0, shift);
            const double branchR = polarizationR / std::max(1, resistanceCount - 1);
            // For R || Q: Z = R / (1 + R*Y*(jw)^n), so Y = tau^n/R.
            row.insert(QStringLiteral("value"), std::pow(tau, exponent) / branchR);
            ++qAdmittanceIndex;
        }
        (*rows)[i] = row;
    }
}

FitRun runLevenbergMarquardt(const ModelContext &ctx, const QVariantList &initialRows,
                            const QVector<FitVariable> &variables, EisFitWeight weight,
                            const EisFitSettingsDto &settings)
{
    FitRun run;
    run.weight = weight;
    run.parameterRows = initialRows;
    const int parameterCount = variables.size();
    if (parameterCount == 0) {
        run.error = QStringLiteral("No free parameters to fit");
        return run;
    }

    QVector<double> x(parameterCount);
    for (int i = 0; i < parameterCount; ++i) {
        const double value = initialRows.at(variables.at(i).rowIndex)
                                 .toMap().value(QStringLiteral("value")).toDouble();
        x[i] = toInternal(value, variables.at(i));
    }

    const int maxEvaluations = settings.maxNfev > 0 ? settings.maxNfev : 1000;
    QElapsedTimer timer;
    timer.start();
    auto timedOut = [&]() {
        return settings.timeoutSec > 0 && timer.elapsed() >= settings.timeoutSec * 1000LL;
    };

    QVector<double> residual;
    if (!residualsFor(ctx, run.parameterRows, weight, &residual)) {
        run.error = QStringLiteral("Initial circuit evaluation failed");
        return run;
    }
    ++run.nfev;
    double cost = squaredNorm(residual);
    double lambda = 1e-3;
    QVector<QVector<double>> lastJacobian;

    while (run.nfev + parameterCount + 1 <= maxEvaluations && !timedOut()) {
        QVector<QVector<double>> jacobian(residual.size(), QVector<double>(parameterCount, 0.0));
        bool jacobianOk = true;
        for (int col = 0; col < parameterCount; ++col) {
            QVector<double> trialX = x;
            const double step = 1e-4 * std::max(1.0, std::abs(x.at(col)));
            trialX[col] += step;
            QVariantList trialRows = run.parameterRows;
            updateRowsFromInternal(trialX, variables, &trialRows);
            QVector<double> trialResidual;
            if (!residualsFor(ctx, trialRows, weight, &trialResidual)
                || trialResidual.size() != residual.size()) {
                jacobianOk = false;
                break;
            }
            ++run.nfev;
            for (int row = 0; row < residual.size(); ++row)
                jacobian[row][col] = (trialResidual.at(row) - residual.at(row)) / step;
        }
        if (!jacobianOk)
            break;

        QVector<QVector<double>> normal = normalMatrix(jacobian);
        QVector<double> gradient(parameterCount, 0.0);
        for (int row = 0; row < residual.size(); ++row)
            for (int col = 0; col < parameterCount; ++col)
                gradient[col] += jacobian[row][col] * residual.at(row);
        for (int i = 0; i < parameterCount; ++i) {
            const double diagonal = std::max(1.0, std::abs(normal[i][i]));
            normal[i][i] += lambda * diagonal;
            gradient[i] = -gradient[i];
        }
        QVector<double> delta;
        if (!solveLinearSystem(normal, gradient, &delta)) {
            lambda *= 10.0;
            if (lambda > 1e18)
                break;
            continue;
        }

        QVector<double> candidateX = x;
        double stepNorm = 0.0;
        for (int i = 0; i < parameterCount; ++i) {
            candidateX[i] += delta.at(i);
            stepNorm += delta.at(i) * delta.at(i);
        }
        QVariantList candidateRows = run.parameterRows;
        updateRowsFromInternal(candidateX, variables, &candidateRows);
        QVector<double> candidateResidual;
        if (!residualsFor(ctx, candidateRows, weight, &candidateResidual)) {
            lambda *= 10.0;
            continue;
        }
        ++run.nfev;
        const double candidateCost = squaredNorm(candidateResidual);
        if (candidateCost < cost) {
            const double improvement = cost - candidateCost;
            x = candidateX;
            run.parameterRows = candidateRows;
            residual = candidateResidual;
            cost = candidateCost;
            lambda = std::max(1e-12, lambda * 0.3);
            lastJacobian = jacobian;
            if (improvement <= 1e-10 * std::max(1.0, cost)
                || stepNorm <= 1e-14 * std::max(1.0, squaredNorm(x))) {
                break;
            }
        } else {
            lambda *= 10.0;
            if (lambda > 1e18)
                break;
        }
    }

    if (timedOut())
        run.error = QStringLiteral("Fit timed out after %1 seconds").arg(settings.timeoutSec);

    if (!ctx.evaluate(run.parameterRows, &run.modelRe, &run.modelIm, &run.fittedInstances)) {
        run.error = QStringLiteral("Final circuit evaluation failed");
        return run;
    }
    ++run.nfev;
    run.chisqr = cost;
    run.pseudoChisqr = 0.0;
    for (int i = 0; i < ctx.frequencies.size(); ++i) {
        const double dr = run.modelRe.at(i) - ctx.dataRe.at(i);
        const double di = run.modelIm.at(i) - ctx.dataIm.at(i);
        const double modulus2 = std::max(ctx.dataRe.at(i) * ctx.dataRe.at(i)
                                             + ctx.dataIm.at(i) * ctx.dataIm.at(i), kTiny);
        run.pseudoChisqr += (dr * dr + di * di) / modulus2;
    }

    run.stderrValues.fill(0.0, run.parameterRows.size());
    if (!lastJacobian.isEmpty()) {
        const QVector<QVector<double>> normal = normalMatrix(lastJacobian);
        const int dof = std::max(1, 2 * int(ctx.frequencies.size()) - parameterCount);
        const double variance = cost / dof;
        for (int i = 0; i < parameterCount; ++i) {
            QVector<double> unit(parameterCount, 0.0);
            unit[i] = 1.0;
            QVector<double> covarianceColumn;
            if (solveLinearSystem(normal, unit, &covarianceColumn)) {
                const double internalStd = std::sqrt(std::max(0.0, covarianceColumn.at(i) * variance));
                run.stderrValues[variables.at(i).rowIndex] =
                    std::abs(valueDerivative(x.at(i), variables.at(i))) * internalStd;
            }
        }
    }
    run.ok = true;
    return run;
}

QVector<FitVariable> buildVariables(const QVariantList &rows)
{
    QVector<FitVariable> variables;
    for (int i = 0; i < rows.size(); ++i) {
        const QVariantMap row = rows.at(i).toMap();
        if (row.value(QStringLiteral("fixed")).toBool())
            continue;
        FitVariable variable;
        variable.rowIndex = i;
        variable.hasLower = row.value(QStringLiteral("lower_enabled")).toBool();
        variable.hasUpper = row.value(QStringLiteral("upper_enabled")).toBool();
        variable.lower = row.value(QStringLiteral("lower_limit")).toDouble();
        variable.upper = row.value(QStringLiteral("upper_limit")).toDouble();
        if (variable.hasUpper && variable.upper >= kHugeBound)
            variable.hasUpper = false;
        if (variable.hasLower && variable.hasUpper && variable.upper <= variable.lower)
            variable.hasUpper = false;
        variables.append(variable);
    }
    return variables;
}

QVariantMap packageResult(const ModelContext &ctx, const EisFitSettingsDto &settings,
                          EisCnlsMethod resolvedMethod, const FitRun &run)
{
    const int ndata = 2 * ctx.frequencies.size();
    const int parameterCount = buildVariables(run.parameterRows).size();
    const int nfree = std::max(1, ndata - parameterCount);
    const double redChisqr = run.chisqr / nfree;
    const double safeChi = std::max(run.chisqr, 1e-300);

    QVariantMap parameters;
    for (int i = 0; i < run.parameterRows.size(); ++i) {
        const QVariantMap row = run.parameterRows.at(i).toMap();
        QVariantMap parameter;
        parameter.insert(QStringLiteral("value"), row.value(QStringLiteral("value")));
        parameter.insert(QStringLiteral("stderr"), run.stderrValues.value(i));
        parameter.insert(QStringLiteral("fixed"), row.value(QStringLiteral("fixed")));
        parameter.insert(QStringLiteral("unit"), row.value(QStringLiteral("unit")));
        const double val = row.value(QStringLiteral("value")).toDouble();
        const double lo = row.value(QStringLiteral("lower_limit")).toDouble();
        const double hi = row.value(QStringLiteral("upper_limit")).toDouble();
        const bool limited = (std::isfinite(lo) && std::isfinite(hi) && hi > lo)
                             && (std::abs(val - lo) <= 1e-6 * std::max(1.0, std::abs(lo))
                                 || std::abs(val - hi) <= 1e-6 * std::max(1.0, std::abs(hi)));
        parameter.insert(QStringLiteral("limited"), limited);
        QVariantMap element = parameters.value(row.value(QStringLiteral("element")).toString()).toMap();
        element.insert(row.value(QStringLiteral("key")).toString(), parameter);
        parameters.insert(row.value(QStringLiteral("element")).toString(), element);
    }

    const QString extendedCdc = buildExtendedCdcFromAst(ctx.root, run.fittedInstances);
    QVariantList frequencies;
    QVariantList realImpedances;
    QVariantList imaginaryImpedances;
    QVariantList realResiduals;
    QVariantList imaginaryResiduals;
    QVariantList markerRows;
    for (int i = 0; i < ctx.frequencies.size(); ++i) {
        frequencies.append(ctx.frequencies.at(i));
        realImpedances.append(run.modelRe.at(i));
        imaginaryImpedances.append(run.modelIm.at(i));
        realResiduals.append(ctx.dataRe.at(i) - run.modelRe.at(i));
        imaginaryResiduals.append(ctx.dataIm.at(i) - run.modelIm.at(i));
        markerRows.append(spectrumRow(i + 1, ctx.frequencies.at(i),
                                       Complex(run.modelRe.at(i), run.modelIm.at(i))));
    }

    // DearEIS draws fitted curves on an interpolated logarithmic frequency
    // grid. Include the measured frequencies as well so residual lookup stays exact.
    QVector<double> plotFrequencies = ctx.frequencies;
    const auto frequencyRange = std::minmax_element(ctx.frequencies.cbegin(),
                                                     ctx.frequencies.cend());
    const double minFrequency = *frequencyRange.first;
    const double maxFrequency = *frequencyRange.second;
    if (minFrequency > 0.0 && maxFrequency > minFrequency) {
        const int count = std::max(2, int(std::ceil(std::log10(maxFrequency / minFrequency) * 100.0)) + 1);
        const double lo = std::log10(minFrequency);
        const double hi = std::log10(maxFrequency);
        for (int i = 0; i < count; ++i)
            plotFrequencies.append(std::pow(10.0, lo + (hi - lo) * i / (count - 1)));
    }
    std::sort(plotFrequencies.begin(), plotFrequencies.end());
    plotFrequencies.erase(std::unique(plotFrequencies.begin(), plotFrequencies.end()),
                          plotFrequencies.end());
    ModelContext plotContext = ctx;
    plotContext.frequencies = plotFrequencies;
    QVariantList rows;
    QVector<double> plotRe;
    QVector<double> plotIm;
    if (plotContext.evaluate(run.parameterRows, &plotRe, &plotIm)) {
        rows.reserve(plotFrequencies.size());
        for (int i = 0; i < plotFrequencies.size(); ++i)
            rows.append(spectrumRow(i + 1, plotFrequencies.at(i),
                                    Complex(plotRe.at(i), plotIm.at(i))));
    } else {
        rows = markerRows;
    }

    QVariantMap settingsMap;
    settingsMap.insert(QStringLiteral("cdc"), settings.cdc);
    settingsMap.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    settingsMap.insert(QStringLiteral("weight"), fitWeightToString(settings.weight));
    settingsMap.insert(QStringLiteral("max_nfev"), settings.maxNfev);
    settingsMap.insert(QStringLiteral("timeout"), settings.timeoutSec);

    QVariantMap result;
    result.insert(QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    result.insert(QStringLiteral("timestamp"), QDateTime::currentSecsSinceEpoch());
    result.insert(QStringLiteral("cdc"), extendedCdc);
    result.insert(QStringLiteral("extended_cdc"), extendedCdc);
    result.insert(QStringLiteral("parameters"), parameters);
    result.insert(QStringLiteral("frequencies"), frequencies);
    result.insert(QStringLiteral("real_impedances"), realImpedances);
    result.insert(QStringLiteral("imaginary_impedances"), imaginaryImpedances);
    result.insert(QStringLiteral("real_residuals"), realResiduals);
    result.insert(QStringLiteral("imaginary_residuals"), imaginaryResiduals);
    result.insert(QStringLiteral("marker_rows"), markerRows);
    result.insert(QStringLiteral("rows"), rows);
    result.insert(QStringLiteral("pseudo_chisqr"), run.pseudoChisqr);
    result.insert(QStringLiteral("chisqr"), run.chisqr);
    result.insert(QStringLiteral("red_chisqr"), redChisqr);
    result.insert(QStringLiteral("aic"), ndata * std::log(safeChi / ndata) + 2 * parameterCount);
    result.insert(QStringLiteral("bic"), ndata * std::log(safeChi / ndata)
                      + parameterCount * std::log(std::max(1, ndata)));
    result.insert(QStringLiteral("ndata"), ndata);
    result.insert(QStringLiteral("nfree"), nfree);
    result.insert(QStringLiteral("nfev"), run.nfev);
    result.insert(QStringLiteral("method"), cnlsMethodToString(resolvedMethod));
    result.insert(QStringLiteral("weight"), fitWeightToString(run.weight));
    result.insert(QStringLiteral("settings"), settingsMap);
    result.insert(QStringLiteral("statisticsText"),
                  QStringLiteral("pseudo-χ² = %1    RMSE = %2 Ω    函数计算 = %3")
                      .arg(run.pseudoChisqr, 0, 'e', 3)
                      .arg(std::sqrt(run.chisqr / std::max(1, ndata)), 0, 'g', 5)
                      .arg(run.nfev));
    return result;
}

} // namespace

bool EisCeresFitter::isAvailable()
{
    return true;
}

QVariantMap EisCeresFitter::fit(const EisDataSet &data, const EisFitSettingsDto &settings,
                                QString *errorOut)
{
    ModelContext ctx;
    for (int i = 0; i < data.frequencies.size(); ++i) {
        if (data.mask.value(i, false) || data.frequencies.at(i) <= 0.0)
            continue;
        ctx.frequencies.append(data.frequencies.at(i));
        ctx.dataRe.append(data.realImpedances.at(i));
        ctx.dataIm.append(data.imagImpedances.at(i));
    }
    if (ctx.frequencies.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("No unmasked positive-frequency data points");
        return {};
    }

    QString parseError;
    ctx.root = normalizedCircuitAst(settings.cdc, &parseError);
    if (ctx.root.children.isEmpty() && ctx.root.element.isEmpty()) {
        if (errorOut)
            *errorOut = parseError.isEmpty() ? QStringLiteral("Invalid CDC") : parseError;
        return {};
    }
    QHash<QString, int> counters;
    collectElements(ctx.root, &counters, &ctx.baseInstances);
    for (const ElementInstance &instance : ctx.baseInstances) {
        if (!EisImpedanceCore::isElementSupportedInCpp(instance.symbol)) {
            if (errorOut)
                *errorOut = QStringLiteral("Element %1 is not supported by the C++ impedance model")
                                .arg(instance.symbol);
            return {};
        }
    }

    QVariantList initialRows = parametersFromInstances(ctx.baseInstances);
    seedParametersFromData(ctx, &initialRows, settings.cdc.contains(QLatin1Char('{')));
    const QVector<FitVariable> variables = buildVariables(initialRows);
    if (variables.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("No free parameters to fit");
        return {};
    }

    const QVector<EisFitWeight> weights = settings.weight == EisFitWeight::Auto
        ? QVector<EisFitWeight>{EisFitWeight::Unity, EisFitWeight::Proportional,
                                EisFitWeight::Modulus, EisFitWeight::Boukamp}
        : QVector<EisFitWeight>{settings.weight};
    FitRun best;
    QStringList errors;
    for (EisFitWeight weight : weights) {
        FitRun run = runLevenbergMarquardt(ctx, initialRows, variables, weight, settings);
        if (!run.ok) {
            if (!run.error.isEmpty())
                errors.append(run.error);
            continue;
        }
        if (!best.ok || run.pseudoChisqr < best.pseudoChisqr)
            best = run;
    }
    if (!best.ok) {
        if (errorOut)
            *errorOut = errors.isEmpty() ? QStringLiteral("C++ CNLS fitting failed")
                                         : errors.join(QStringLiteral("; "));
        return {};
    }

    // Pure C++ engine: Levenberg-Marquardt only (DearEIS/pyimpspec expose more lmfit methods).
    Q_UNUSED(settings.method);
    return packageResult(ctx, settings, EisCnlsMethod::LeastSq, best);
}

} // namespace Ms
