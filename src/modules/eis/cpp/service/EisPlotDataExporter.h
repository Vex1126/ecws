#pragma once

#include <QString>
#include <QVariantList>

namespace Ms {

/** DearEIS COPY_PLOT_DATA — tabular plot series for clipboard (CSV). */
QString exportSpectrumPlotCsv(const QVariantList &rows, const QString &plotKind, bool useAdmittance);

/** Fitting tab — data rows with optional fit overlay; residuals from data vs overlay. */
QString exportFitPlotCsv(const QVariantList &dataRows, const QVariantList &overlayRows,
                         const QString &plotKind, bool useAdmittance);

} // namespace Ms
