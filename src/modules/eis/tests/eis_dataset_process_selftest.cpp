#include "EisDataSetProcessor.h"

#include <cstdio>

static int gFail = 0;

static void expectTrue(bool cond, const char *msg)
{
    if (!cond) {
        std::fprintf(stderr, "FAIL: %s\n", msg);
        ++gFail;
    }
}

int main()
{
    using namespace Ms;

    EisDataSet a = EisDataSet::fromSpectrumArrays({1000.0, 100.0, 10.0}, {100.0, 110.0, 120.0},
                                                  {-5.0, -6.0, -7.0}, QStringLiteral("A"));
    EisDataSet b = EisDataSet::fromSpectrumArrays({1000.0, 100.0, 10.0}, {200.0, 210.0, 220.0},
                                                  {-10.0, -11.0, -12.0}, QStringLiteral("B"));

    const auto avg = EisDataSetProcessor::average({a, b}, QStringLiteral("Average"));
    expectTrue(avg.ok, "average ok");
    expectTrue(qAbs(avg.dataSet.realImpedances[0] - 150.0) < 1e-9, "average Re");

    EisDataSetProcessor::InterpolateOptions opts;
    opts.numPoints = 5;
    opts.numIterations = 2;
    opts.replaceWithSmoothed.insert(1, true);
    const auto interp = EisDataSetProcessor::interpolate(a, opts);
    expectTrue(interp.ok, "interpolate ok");
    expectTrue(interp.dataSet.label.contains(QStringLiteral("interpolated")), "interpolate label");

    EisDataSetProcessor::ImpedanceSpec par;
    par.mode = EisDataSetProcessor::ImpedanceMode::Constant;
    par.constantRe = 500.0;
    const auto parallel = EisDataSetProcessor::addParallelImpedance(a, par);
    expectTrue(parallel.ok, "parallel ok");

    EisDataSetProcessor::ImpedanceSpec sub;
    sub.mode = EisDataSetProcessor::ImpedanceMode::Constant;
    sub.constantRe = 150.0;
    const auto subtract = EisDataSetProcessor::subtractImpedance(a, sub);
    expectTrue(subtract.ok, "subtract ok");
    expectTrue(qAbs(subtract.dataSet.realImpedances[0] - (100.0 - 150.0)) < 1e-9, "subtract Re");

    b.mask.insert(0, true);
    const auto maskCopy = EisDataSetProcessor::copyMask(a, b);
    expectTrue(maskCopy.ok && maskCopy.dataSet.mask.value(0, false), "copy mask");

    const QHash<int, bool> toggled =
        EisDataSetProcessor::toggleMaskRange(a, 0, 1, false, false);
    expectTrue(toggled.value(0, false) != a.mask.value(0, false)
                   || toggled.value(1, false) != a.mask.value(1, false),
               "toggle range changes mask");

    if (gFail == 0)
        std::fprintf(stderr, "[dataset-process] OK\n");
    else
        std::fprintf(stderr, "[dataset-process] FAIL count=%d\n", gFail);
    return gFail == 0 ? 0 : 1;
}
