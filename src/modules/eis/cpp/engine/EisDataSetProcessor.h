#pragma once

#include "EisDataSet.h"

#include <QHash>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

namespace Ms {

/** DearEIS data_sets process dialogs — pure C++ spectrum transforms. */
class EisDataSetProcessor
{
public:
    struct ProcessResult {
        bool ok = false;
        QString error;
        EisDataSet dataSet;
    };

    static bool frequenciesMatch(const QVector<double> &a, const QVector<double> &b, double rtol = 1e-3);

    static ProcessResult average(const QVector<EisDataSet> &sources, const QString &label);
    static ProcessResult copyMask(const EisDataSet &target, const EisDataSet &source);
    static QHash<int, bool> toggleMaskRange(const EisDataSet &source, int fromIndex, int toIndex,
                                            bool excludeAll, bool includeAll);

    struct InterpolateOptions {
        int numPoints = 5;
        int numIterations = 3;
        bool polar = true;
        QHash<int, bool> replaceWithSmoothed;
        QHash<int, std::pair<double, double>> manualOverrides; // index -> (re, im)
    };
    static ProcessResult interpolate(const EisDataSet &source, const InterpolateOptions &opts);

    enum class ImpedanceMode { Constant, Circuit, Fit, DataSet };

    struct ImpedanceSpec {
        ImpedanceMode mode = ImpedanceMode::Constant;
        double constantRe = 0.0;
        double constantNegIm = 0.0; // UI stores -Im(Z)
        QString cdc;
        QVariantList parameters;
        EisDataSet referenceDataSet;
        QVariantMap fitResult;
    };

    static ProcessResult addParallelImpedance(const EisDataSet &source, const ImpedanceSpec &spec);
    static ProcessResult subtractImpedance(const EisDataSet &source, const ImpedanceSpec &spec);

    /** Preview rows for dialogs (spectrumRowToVariantMap format). */
    static QVariantList rowsFromDataSet(const EisDataSet &ds, bool includeMasked = true);
    static QVariantList previewAverageCurve(const QVector<EisDataSet> &sources);
};

} // namespace Ms
