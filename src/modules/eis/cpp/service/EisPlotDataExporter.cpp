#include "EisPlotDataExporter.h"

#include <cmath>
#include <algorithm>

namespace Ms {
namespace {

struct PlotRow {
    double freq = 0;
    double re = 0;
    double negIm = 0;
    double mod = 0;
    double negPhase = 0;
};

PlotRow enrichedRow(const QVariant &v, bool useAdmittance, bool *ok)
{
    PlotRow out;
    *ok = false;
    const QVariantMap m = v.toMap();
    if (m.value(QStringLiteral("hidden")).toBool())
        return out;

    double re = m.value(QStringLiteral("re")).toDouble();
    double imZ = -m.value(QStringLiteral("negIm")).toDouble();
    if (useAdmittance) {
        const double den = re * re + imZ * imZ;
        if (den > 1e-30) {
            const double yre = re / den;
            const double yim = -imZ / den;
            re = yre;
            imZ = -yim;
        }
    }

    out.freq = m.value(QStringLiteral("freq")).toDouble();
    out.re = re;
    out.negIm = -imZ;
    out.mod = std::sqrt(re * re + imZ * imZ);
    out.negPhase = -std::atan2(imZ, re) * 180.0 / M_PI;
    *ok = true;
    return out;
}

QString csvCell(double v)
{
    if (!std::isfinite(v))
        return QString();
    return QString::number(v, 'g', 12);
}

} // namespace

QString exportSpectrumPlotCsv(const QVariantList &rows, const QString &plotKind, bool useAdmittance)
{
    QVector<PlotRow> pts;
    pts.reserve(rows.size());
    for (const QVariant &v : rows) {
        bool ok = false;
        const PlotRow r = enrichedRow(v, useAdmittance, &ok);
        if (ok)
            pts.append(r);
    }
    if (pts.isEmpty())
        return {};

    std::sort(pts.begin(), pts.end(), [](const PlotRow &a, const PlotRow &b) {
        return a.freq < b.freq;
    });

    const bool admittance = useAdmittance;
    QStringList header;
    if (plotKind == QStringLiteral("bode")) {
        header << (admittance ? QStringLiteral("f (Hz)")
                              : QStringLiteral("f (Hz)"))
               << (admittance ? QStringLiteral("Mod(Y) (S)") : QStringLiteral("Mod(Z) (ohm)"))
               << (admittance ? QStringLiteral("Phase(Y) (°)") : QStringLiteral("-Phase(Z) (°)"));
    } else if (plotKind == QStringLiteral("impedance")) {
        header << QStringLiteral("f (Hz)")
               << (admittance ? QStringLiteral("Re(Y) (S)") : QStringLiteral("Re(Z) (ohm)"))
               << (admittance ? QStringLiteral("Im(Y) (S)") : QStringLiteral("-Im(Z) (ohm)"));
    } else {
        header << QStringLiteral("f (Hz)")
               << (admittance ? QStringLiteral("Re(Y) (S)") : QStringLiteral("Re(Z) (ohm)"))
               << (admittance ? QStringLiteral("Im(Y) (S)") : QStringLiteral("-Im(Z) (ohm)"));
    }

    QStringList lines;
    lines << header.join(QLatin1Char(','));
    for (const PlotRow &r : pts) {
        QStringList cells;
        cells << csvCell(r.freq);
        if (plotKind == QStringLiteral("bode")) {
            cells << csvCell(r.mod) << csvCell(r.negPhase);
        } else {
            cells << csvCell(r.re) << csvCell(r.negIm);
        }
        lines << cells.join(QLatin1Char(','));
    }
    return lines.join(QLatin1Char('\n'));
}

QString exportFitPlotCsv(const QVariantList &dataRows, const QVariantList &overlayRows,
                         const QString &plotKind, bool useAdmittance)
{
    if (plotKind == QStringLiteral("residuals")) {
        QVector<PlotRow> dataPts;
        QVector<PlotRow> fitPts;
        for (const QVariant &v : dataRows) {
            bool ok = false;
            const PlotRow r = enrichedRow(v, useAdmittance, &ok);
            if (ok)
                dataPts.append(r);
        }
        for (const QVariant &v : overlayRows) {
            bool ok = false;
            const PlotRow r = enrichedRow(v, useAdmittance, &ok);
            if (ok)
                fitPts.append(r);
        }
        if (dataPts.isEmpty() || fitPts.isEmpty())
            return {};
        std::sort(dataPts.begin(), dataPts.end(),
                  [](const PlotRow &a, const PlotRow &b) { return a.freq < b.freq; });
        std::sort(fitPts.begin(), fitPts.end(),
                  [](const PlotRow &a, const PlotRow &b) { return a.freq < b.freq; });

        QStringList lines;
        lines << QStringLiteral("f (Hz),Re residual (%),Im residual (%)");
        int fi = 0;
        for (const PlotRow &d : dataPts) {
            while (fi + 1 < fitPts.size()
                   && std::abs(fitPts.at(fi + 1).freq - d.freq)
                          < std::abs(fitPts.at(fi).freq - d.freq))
                ++fi;
            const PlotRow &f = fitPts.at(fi);
            if (std::abs(f.freq - d.freq) > 1e-6 * std::max(1.0, d.freq))
                continue;
            const double denom = std::max(1e-300, d.mod);
            const double dr = (d.re - f.re) / denom * 100.0;
            const double di = (f.negIm - d.negIm) / denom * 100.0;
            lines << csvCell(d.freq) + QLatin1Char(',') + csvCell(dr) + QLatin1Char(',')
                    + csvCell(di);
        }
        return lines.join(QLatin1Char('\n'));
    }

    QString text = exportSpectrumPlotCsv(dataRows, plotKind, useAdmittance);
    if (overlayRows.isEmpty())
        return text;
    const QString overlayText = exportSpectrumPlotCsv(overlayRows, plotKind, useAdmittance);
    if (overlayText.isEmpty())
        return text;
    if (text.isEmpty())
        return QStringLiteral("# Fit\n") + overlayText;
    return text + QStringLiteral("\n\n# Fit\n") + overlayText;
}

} // namespace Ms
