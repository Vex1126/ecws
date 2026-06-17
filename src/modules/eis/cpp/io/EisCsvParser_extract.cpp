#include "EisCsvParserInternal.h"

#include <QtMath>


namespace Ms {

namespace EisCsvDetail {


bool extractSpectrum(const CsvTable &table, const ColumnMap &cols, bool phaseInDegrees,
                     QVector<double> *freq, QVector<double> *re, QVector<double> *im, QString *errorOut)
{
    freq->clear();
    re->clear();
    im->clear();

    const int fIdx = cols.index.value(QStringLiteral("frequency"));
    const bool useReIm = cols.index.contains(QStringLiteral("real")) && cols.index.contains(QStringLiteral("imaginary"));
    const int reIdx = cols.index.value(QStringLiteral("real"), -1);
    const int imIdx = cols.index.value(QStringLiteral("imaginary"), -1);
    const int magIdx = cols.index.value(QStringLiteral("magnitude"), -1);
    const int phaseIdx = cols.index.value(QStringLiteral("phase"), -1);

    QVector<double> mag;
    QVector<double> phase;

    for (const QStringList &row : table.rows) {
        if (row.size() <= fIdx)
            continue;

        bool okF = false;
        const double f = parseLocaleDouble(row.at(fIdx), &okF);
        if (!okF)
            continue;

        if (useReIm) {
            if (row.size() <= qMax(reIdx, imIdx))
                continue;
            bool okRe = false, okIm = false;
            double rev = parseLocaleDouble(row.at(reIdx), &okRe);
            double imv = parseLocaleDouble(row.at(imIdx), &okIm);
            if (!okRe || !okIm)
                continue;
            if (cols.negative.value(QStringLiteral("real")))
                rev *= -1.0;
            if (cols.negative.value(QStringLiteral("imaginary")))
                imv *= -1.0;
            freq->append(f);
            re->append(rev);
            im->append(imv);
        } else {
            if (row.size() <= qMax(magIdx, phaseIdx))
                continue;
            bool okMag = false, okPhi = false;
            const double m = parseLocaleDouble(row.at(magIdx), &okMag);
            double phi = parseLocaleDouble(row.at(phaseIdx), &okPhi);
            if (!okMag || !okPhi)
                continue;
            if (cols.negative.value(QStringLiteral("phase")))
                phi *= -1.0;
            freq->append(f);
            mag.append(m);
            phase.append(phi);
        }
    }

    if (!mag.isEmpty()) {
        re->clear();
        im->clear();
        for (int i = 0; i < mag.size(); ++i) {
            double phiRad = phase[i];
            if (phaseInDegrees)
                phiRad = qDegreesToRadians(phiRad);
            re->append(mag[i] * qCos(phiRad));
            im->append(mag[i] * qSin(phiRad));
        }
    }

    if (freq->size() != re->size() || freq->isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("No valid impedance rows in CSV");
        return false;
    }
    return true;
}

QVector<EisDataSet> splitSweeps(const QVector<double> &freq, const QVector<double> &re,
                                const QVector<double> &im, const QString &label, const QString &path,
                                QString *errorOut)
{
    QVector<EisDataSet> out;
    QVector<double> f = freq;
    QVector<double> r = re;
    QVector<double> z = im;

    if (f.size() < 2) {
        if (!f.isEmpty())
            out.append(EisDataSet::fromSpectrumArrays(f, r, z, label, path));
        return out;
    }

    const bool decreasing = f[0] > f[1];
    while (!f.isEmpty()) {
        int splitAt = 1;
        for (; splitAt < f.size(); ++splitAt) {
            if (decreasing) {
                if (f[splitAt - 1] > f[splitAt])
                    continue;
                if (f[splitAt - 1] < f[splitAt])
                    break;
            } else {
                if (f[splitAt - 1] < f[splitAt])
                    continue;
                if (f[splitAt - 1] > f[splitAt])
                    break;
            }
            break;
        }
        if (splitAt >= f.size())
            splitAt = f.size();

        QVector<double> fPart(f.constBegin(), f.constBegin() + splitAt);
        QVector<double> rPart(r.constBegin(), r.constBegin() + splitAt);
        QVector<double> zPart(z.constBegin(), z.constBegin() + splitAt);
        out.append(EisDataSet::fromSpectrumArrays(fPart, rPart, zPart, label, path));

        f.remove(0, splitAt);
        r.remove(0, splitAt);
        z.remove(0, splitAt);
    }

    if (!f.isEmpty() && errorOut)
        *errorOut = QStringLiteral("Could not split all frequency sweeps in CSV");
    return out;
}

bool tryParseTable(const CsvTable &table, const QString &path, const QString &label, bool phaseInDegrees,
                   QVector<EisDataSet> *results, QString *errorOut)
{
    ColumnMap cols;
    QString colErr;
    if (!detectColumns(table.headers, &cols, &colErr)) {
        if (errorOut)
            *errorOut = colErr;
        return false;
    }

    QVector<double> f, re, im;
    QString extractErr;
    if (!extractSpectrum(table, cols, phaseInDegrees, &f, &re, &im, &extractErr)) {
        if (errorOut)
            *errorOut = extractErr;
        return false;
    }

    QVector<EisDataSet> sets = splitSweeps(f, re, im, label, path, errorOut);
    if (sets.isEmpty())
        return false;

    if (sets.size() > 1) {
        for (int i = 0; i < sets.size(); ++i)
            sets[i].label = QStringLiteral("%1 (%2)").arg(label).arg(i + 1);
    }
    *results = sets;
    return true;
}

CsvTable widenSeparator(const QString &text, CsvSepMode primary)
{
    CsvTable t = parseTextTable(text, primary, true);
    if (!t.headers.isEmpty() && t.headers.size() > 1)
        return t;

    const CsvSepMode fallbacks[] = {CsvSepMode::Tab, CsvSepMode::Whitespace, CsvSepMode::Semicolon,
                                    CsvSepMode::Comma};
    for (CsvSepMode mode : fallbacks) {
        if (mode == primary)
            continue;
        CsvTable candidate = parseTextTable(text, mode, true);
        if (candidate.headers.size() > 1 || (!candidate.rows.isEmpty() && candidate.rows.first().size() > 1)) {
            if (candidate.headers.isEmpty() && !candidate.rows.isEmpty()
                && candidate.rows.first().size() >= 3) {
                candidate.headers = {QStringLiteral("f"), QStringLiteral("re"), QStringLiteral("im")};
            }
            return candidate;
        }
    }
    return t;
}

} // namespace EisCsvDetail

} // namespace Ms
