#pragma once

#include <QtCore/QString>
#include <QtCore/QStringList>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>

namespace Ms {

/** DearEIS FitSimOutput — pure C++ clipboard export (no pyimpspec). */
enum class FitSimOutputKind {
    CdcBasic,
    CdcExtended,
    CsvDataTable,
    CsvParametersTable,
    CsvStatisticsTable,
    JsonParametersTable,
    JsonStatisticsTable,
    LatexDiagram,
    LatexExpr,
    LatexParametersTable,
    LatexStatisticsTable,
    MarkdownParametersTable,
    MarkdownStatisticsTable,
    SvgDiagram,
    SvgDiagramNoLabels,
    SympyExpr,
    SympyExprValues,
};

QString fitSimOutputLabel(FitSimOutputKind kind);
QStringList fitSimOutputLabels(bool includeStatistics);
FitSimOutputKind fitSimOutputKindFromIndex(int index, bool includeStatistics);

QString exportFitSimOutput(FitSimOutputKind kind, const QVariantMap &fitOrSim,
                             const QVariantList &dataRows, bool isFitResult);

} // namespace Ms
