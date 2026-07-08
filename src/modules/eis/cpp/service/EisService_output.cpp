#include "EisService.h"

#include "EisFitSimOutputExporter.h"
#include "EisPlotDataExporter.h"
#include "EisProject.h"

#include <QClipboard>
#include <QCoreApplication>
#include <QGuiApplication>

namespace Ms {

namespace {

QVariantMap fullFitResultMap(const EisProject &project, const QString &dataUuid, const QString &fitUuid)
{
    if (dataUuid.isEmpty() || fitUuid.isEmpty())
        return {};
    for (const QVariant &v : project.fitResults(dataUuid)) {
        const QVariantMap fit = v.toMap();
        if (fit.value(QStringLiteral("uuid")).toString() == fitUuid)
            return fit;
    }
    return {};
}

QVariantMap fullSimulationMap(const EisProject &project, const QString &simUuid)
{
    if (simUuid.isEmpty())
        return {};
    for (const QVariant &v : project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() == simUuid)
            return sim;
    }
    return {};
}

} // namespace

QStringList EisService::fitSimOutputLabels(bool includeStatistics) const
{
    return Ms::fitSimOutputLabels(includeStatistics);
}

QString EisService::buildFitSimOutput(int outputIndex, bool isFit) const
{
    const FitSimOutputKind kind = fitSimOutputKindFromIndex(outputIndex, isFit);
    if (isFit) {
        const QVariantMap fit = fullFitResultMap(m_project, m_activeDataSetUuid, m_activeFitUuid);
        if (fit.isEmpty())
            return {};
        return exportFitSimOutput(kind, fit, m_spectrumRows, true);
    }
    const QVariantMap sim = fullSimulationMap(m_project, m_activeSimulationUuid);
    if (sim.isEmpty())
        return {};
    return exportFitSimOutput(kind, sim, m_spectrumRows, false);
}

bool EisService::copyFitSimOutputToClipboard(int outputIndex, bool isFit)
{
    const QString text = buildFitSimOutput(outputIndex, isFit);
    if (text.isEmpty())
        return false;
    if (QGuiApplication *app = qobject_cast<QGuiApplication *>(QCoreApplication::instance())) {
        if (QClipboard *cb = app->clipboard())
            cb->setText(text);
        return true;
    }
    return false;
}

bool EisService::copyFitPlotToClipboard(const QString &plotKind, bool useAdmittance)
{
    const QVariantList overlay = spectrumRowsForFit(m_activeDataSetUuid, m_activeFitUuid);
    const QString text = exportFitPlotCsv(m_spectrumRows, overlay, plotKind, useAdmittance);
    if (text.isEmpty())
        return false;
    if (QGuiApplication *app = qobject_cast<QGuiApplication *>(QCoreApplication::instance())) {
        if (QClipboard *cb = app->clipboard())
            cb->setText(text);
        return true;
    }
    return false;
}

} // namespace Ms
