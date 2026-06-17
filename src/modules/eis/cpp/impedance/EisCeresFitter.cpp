#include "EisCeresFitter.h"

#include "EisDataSet.h"
#include "EisPyimpspecBridge.h"
#include "EisTypes.h"

#include <QDateTime>
#include <QUuid>
#include <QtGlobal>
#include <cmath>

#ifdef MS_EIS_HAS_CERES
#include <ceres/ceres.h>
#endif

namespace Ms {

namespace {

QString weightKey(EisFitWeight weight)
{
    return fitWeightToString(weight);
}

#ifdef MS_EIS_HAS_CERES

struct CeresFitContext {
    QString extendedCdc;
    QVariantList allParameters;
    QVector<double> frequencies;
    QVector<double> dataRe;
    QVector<double> dataIm;
    QString weight;
    int numFree = 0;

    QVariantMap evaluate(const double *freeParams) const
    {
        QVariantList freeValues;
        freeValues.reserve(numFree);
        for (int i = 0; i < numFree; ++i)
            freeValues.append(freeParams[i]);

        QVariantMap req;
        req.insert(QStringLiteral("cmd"), QStringLiteral("evaluate_impedance"));
        req.insert(QStringLiteral("extended_cdc"), extendedCdc);
        req.insert(QStringLiteral("parameters"), allParameters);
        req.insert(QStringLiteral("free_values"), freeValues);
        QVariantList freqList;
        for (double f : frequencies)
            freqList.append(f);
        req.insert(QStringLiteral("frequencies"), freqList);
        return EisPyimpspecBridge::instance().invoke(req, 120000);
    }

    static void residualWeights(EisFitWeight weight, double dataRe, double dataIm, double *wRe,
                                double *wIm)
    {
        switch (weight) {
        case EisFitWeight::Proportional:
            *wRe = 1.0 / std::max(dataRe * dataRe, 1e-24);
            *wIm = 1.0 / std::max(dataIm * dataIm, 1e-24);
            break;
        case EisFitWeight::Unity:
            *wRe = *wIm = 1.0;
            break;
        case EisFitWeight::Modulus:
        case EisFitWeight::Auto:
        default:
            *wRe = 1.0 / std::max(std::abs(dataRe), 1e-12);
            *wIm = 1.0 / std::max(std::abs(dataIm), 1e-12);
            break;
        }
    }
};

struct ImpedanceResidualFunctor {
    explicit ImpedanceResidualFunctor(const CeresFitContext *ctx)
        : ctx_(ctx)
    {
    }

    bool operator()(double const *const *parameters, double *residuals) const
    {
        const QVariantMap eval = ctx_->evaluate(parameters[0]);
        if (!eval.value(QStringLiteral("ok")).toBool())
            return false;

        const QVariantList modelRe = eval.value(QStringLiteral("real")).toList();
        const QVariantList modelIm = eval.value(QStringLiteral("imaginary")).toList();
        const int n = ctx_->frequencies.size();
        if (modelRe.size() != n || modelIm.size() != n)
            return false;

        for (int i = 0; i < n; ++i) {
            const double mr = modelRe.at(i).toDouble();
            const double mi = modelIm.at(i).toDouble();
            double wRe = 1.0;
            double wIm = 1.0;
            CeresFitContext::residualWeights(fitWeightFromString(ctx_->weight),
                                             ctx_->dataRe[i], ctx_->dataIm[i], &wRe, &wIm);
            residuals[2 * i] = std::sqrt(wRe) * (mr - ctx_->dataRe[i]);
            residuals[2 * i + 1] = std::sqrt(wIm) * (mi - ctx_->dataIm[i]);
        }
        return true;
    }

    const CeresFitContext *ctx_;
};

#endif

} // namespace

bool EisCeresFitter::isAvailable()
{
#ifdef MS_EIS_HAS_CERES
    return EisPyimpspecBridge::instance().isAvailable();
#else
    return false;
#endif
}

QVariantMap EisCeresFitter::fit(const EisDataSet &data, const EisFitSettingsDto &settings,
                                QString *errorOut)
{
#ifdef MS_EIS_HAS_CERES
    if (!EisPyimpspecBridge::instance().isAvailable()) {
        if (errorOut)
            *errorOut = QStringLiteral("pyimpspec bridge is not available");
        return {};
    }

    QVector<double> freq, zRe, zIm;
    for (int i = 0; i < data.frequencies.size(); ++i) {
        if (data.mask.value(i, false))
            continue;
        freq.append(data.frequencies[i]);
        zRe.append(data.realImpedances[i]);
        zIm.append(data.imagImpedances[i]);
    }
    if (freq.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("No unmasked data points");
        return {};
    }

    QVariantMap layoutReq;
    layoutReq.insert(QStringLiteral("cmd"), QStringLiteral("fit_parameter_layout"));
    layoutReq.insert(QStringLiteral("cdc"), settings.cdc);
    const QVariantMap layout = EisPyimpspecBridge::instance().invoke(layoutReq);
    if (!layout.value(QStringLiteral("ok")).toBool()) {
        if (errorOut)
            *errorOut = layout.value(QStringLiteral("error")).toString();
        return {};
    }

    const QVariantList freeParams = layout.value(QStringLiteral("free_parameters")).toList();
    const int numFree = freeParams.size();
    if (numFree <= 0) {
        if (errorOut)
            *errorOut = QStringLiteral("No free parameters to fit");
        return {};
    }

    CeresFitContext ctx;
    ctx.extendedCdc = layout.value(QStringLiteral("extended_cdc")).toString();
    ctx.allParameters = layout.value(QStringLiteral("parameters")).toList();
    ctx.frequencies = freq;
    ctx.dataRe = zRe;
    ctx.dataIm = zIm;
    ctx.weight = weightKey(settings.weight);
    ctx.numFree = numFree;

    QVector<double> x(numFree);
    for (int i = 0; i < numFree; ++i)
        x[i] = freeParams.at(i).toMap().value(QStringLiteral("value")).toDouble();

    ceres::Problem problem;
    auto *costFunctor = new ImpedanceResidualFunctor(&ctx);
    auto *cost =
        new ceres::DynamicNumericDiffCostFunction<ImpedanceResidualFunctor>(costFunctor);
    cost->SetNumResiduals(2 * freq.size());
    cost->AddParameterBlock(numFree);
    problem.AddResidualBlock(cost, nullptr, x.data());

    for (int i = 0; i < numFree; ++i) {
        const QVariantMap pm = freeParams.at(i).toMap();
        const double lower = pm.value(QStringLiteral("lower_limit")).toDouble();
        const double upper = pm.value(QStringLiteral("upper_limit")).toDouble();
        if (pm.value(QStringLiteral("lower_enabled")).toBool()
            && pm.value(QStringLiteral("upper_enabled")).toBool()) {
            problem.SetParameterLowerBound(x.data(), i, lower);
            problem.SetParameterUpperBound(x.data(), i, upper);
        } else if (pm.value(QStringLiteral("lower_enabled")).toBool()) {
            problem.SetParameterLowerBound(x.data(), i, lower);
        } else if (pm.value(QStringLiteral("upper_enabled")).toBool()) {
            problem.SetParameterUpperBound(x.data(), i, upper);
        }
    }

    ceres::Solver::Options options;
    options.max_num_iterations = settings.maxNfev > 0 ? settings.maxNfev : 1000;
    options.function_tolerance = 1e-10;
    options.parameter_tolerance = 1e-10;

    if (settings.method == EisCnlsMethod::Bfgs) {
        options.minimizer_type = ceres::LINE_SEARCH;
        options.line_search_direction_type = ceres::LBFGS;
    } else {
        options.minimizer_type = ceres::TRUST_REGION;
        options.trust_region_strategy_type = ceres::LEVENBERG_MARQUARDT;
    }

    ceres::Solver::Summary summary;
    const ceres::Solver::Summary::TerminationType term =
        ceres::Solve(options, &problem, &summary);

    if (term == ceres::Solver::Summary::FAILURE) {
        if (errorOut)
            *errorOut = QString::fromStdString(summary.message);
        return {};
    }

    QVariantList freeValues;
    for (double v : x)
        freeValues.append(v);

    QVariantMap packReq;
    packReq.insert(QStringLiteral("cmd"), QStringLiteral("package_fit_result"));
    packReq.insert(QStringLiteral("extended_cdc"), ctx.extendedCdc);
    packReq.insert(QStringLiteral("parameters"), ctx.allParameters);
    packReq.insert(QStringLiteral("free_values"), freeValues);
    QVariantList freqList;
    QVariantList dataReList;
    QVariantList dataImList;
    for (int i = 0; i < freq.size(); ++i) {
        freqList.append(freq[i]);
        dataReList.append(zRe[i]);
        dataImList.append(zIm[i]);
    }
    packReq.insert(QStringLiteral("frequencies"), freqList);
    packReq.insert(QStringLiteral("data_real"), dataReList);
    packReq.insert(QStringLiteral("data_imag"), dataImList);
    packReq.insert(QStringLiteral("weight"), ctx.weight);
    packReq.insert(QStringLiteral("num_free"), numFree);
    packReq.insert(QStringLiteral("nfev"), static_cast<int>(summary.num_residual_evaluations));

    const QVariantMap packed = EisPyimpspecBridge::instance().invoke(packReq, 60000);
    if (!packed.value(QStringLiteral("ok")).toBool()) {
        if (errorOut)
            *errorOut = packed.value(QStringLiteral("error")).toString();
        return {};
    }

    QVariantMap result;
    result.insert(QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    result.insert(QStringLiteral("timestamp"), QDateTime::currentSecsSinceEpoch());
    result.insert(QStringLiteral("cdc"), packed.value(QStringLiteral("cdc")));
    result.insert(QStringLiteral("pseudo_chisqr"), packed.value(QStringLiteral("pseudo_chisqr")));
    result.insert(QStringLiteral("chisqr"), packed.value(QStringLiteral("chisqr")));
    result.insert(QStringLiteral("red_chisqr"), packed.value(QStringLiteral("red_chisqr")));
    result.insert(QStringLiteral("ndata"), packed.value(QStringLiteral("ndata")));
    result.insert(QStringLiteral("nfree"), packed.value(QStringLiteral("nfree")));
    result.insert(QStringLiteral("nfev"), packed.value(QStringLiteral("nfev")));
    result.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    result.insert(QStringLiteral("weight"), ctx.weight);
    result.insert(QStringLiteral("parameters"), packed.value(QStringLiteral("parameters")));
    result.insert(QStringLiteral("frequencies"), packed.value(QStringLiteral("frequencies")));
    result.insert(QStringLiteral("real_impedances"),
                  packed.value(QStringLiteral("real_impedances")));
    result.insert(QStringLiteral("imaginary_impedances"),
                  packed.value(QStringLiteral("imaginary_impedances")));
    result.insert(QStringLiteral("rows"), packed.value(QStringLiteral("rows")));

    QVariantMap settingsMap;
    settingsMap.insert(QStringLiteral("cdc"), settings.cdc);
    settingsMap.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    settingsMap.insert(QStringLiteral("weight"), fitWeightToString(settings.weight));
    settingsMap.insert(QStringLiteral("max_nfev"), settings.maxNfev);
    settingsMap.insert(QStringLiteral("timeout"), settings.timeoutSec);
    result.insert(QStringLiteral("settings"), settingsMap);

    const double chi2 = packed.value(QStringLiteral("chisqr")).toDouble();
    const int ndata = packed.value(QStringLiteral("ndata")).toInt();
    result.insert(QStringLiteral("statisticsText"),
                  QStringLiteral("Ceres χ² = %1    RMSE = %2 Ω    迭代 = %3")
                      .arg(chi2 / std::max(1, ndata), 0, 'e', 2)
                      .arg(std::sqrt(chi2 / std::max(1, ndata)), 0, 'f', 2)
                      .arg(summary.num_residual_evaluations));

    result.insert(QStringLiteral("aic"),
                  ndata * std::log(chi2 / ndata + 1e-12) + 2 * numFree);
    result.insert(QStringLiteral("bic"),
                  ndata * std::log(chi2 / ndata + 1e-12) + numFree * std::log(ndata));

    return result;
#else
    Q_UNUSED(data)
    Q_UNUSED(settings)
    if (errorOut)
        *errorOut = QStringLiteral("Ceres Solver was not found at configure time");
    return {};
#endif
}

} // namespace Ms
