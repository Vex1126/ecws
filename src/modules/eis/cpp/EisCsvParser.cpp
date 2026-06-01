#include "EisCsvParser.h"

#include <QFile>
#include <QFileInfo>
#include <QPair>
#include <QRegularExpression>
#include <QtMath>

namespace Ms {

namespace {

double parseLocaleDouble(const QString &text, bool *okOut = nullptr)
{
    QString s = text.trimmed();
    if (s.contains(QLatin1Char(',')) && !s.contains(QLatin1Char('.')))
        s.replace(QLatin1Char(','), QLatin1Char('.'));
    return s.toDouble(okOut);
}

enum class CsvSepMode { Comma, Semicolon, Tab, Whitespace };

struct CsvTable {
    QStringList headers;
    QList<QStringList> rows;
};

struct ColumnMap {
    QHash<QString, int> index;
    QHash<QString, bool> negative;
};

QString readTextFile(const QString &path, QString *errorOut)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        if (errorOut)
            *errorOut = QStringLiteral("Cannot open: %1").arg(path);
        return {};
    }
    const QByteArray raw = file.readAll();
    file.close();

    QString text = QString::fromUtf8(raw);
    if (text.contains(QChar(0xFFFD))) {
        text = QString::fromLatin1(raw);
    }
    return text;
}

QStringList splitLine(const QString &line, CsvSepMode mode)
{
    QString trimmed = line.trimmed();
    if (trimmed.isEmpty())
        return {};

    switch (mode) {
    case CsvSepMode::Comma:
        return trimmed.split(QLatin1Char(','), Qt::KeepEmptyParts);
    case CsvSepMode::Semicolon:
        return trimmed.split(QLatin1Char(';'), Qt::KeepEmptyParts);
    case CsvSepMode::Tab:
        return trimmed.split(QLatin1Char('\t'), Qt::KeepEmptyParts);
    case CsvSepMode::Whitespace:
        return trimmed.split(QRegularExpression(QStringLiteral("\\s+")), Qt::SkipEmptyParts);
    }
    return {};
}

bool rowIsNumericData(const QStringList &cells)
{
    if (cells.size() < 3)
        return false;
    int numeric = 0;
    for (const QString &c : cells) {
        bool ok = false;
        parseLocaleDouble(c, &ok);
        if (ok)
            ++numeric;
    }
    return numeric >= 3;
}

CsvTable parseTextTable(const QString &text, CsvSepMode mode, bool hasHeader)
{
    CsvTable table;
    const QStringList lines = text.split(QLatin1Char('\n'), Qt::KeepEmptyParts);
    bool headerDecided = !hasHeader;
    for (const QString &rawLine : lines) {
        QString line = rawLine.trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#')))
            continue;

        QStringList cells = splitLine(line, mode);
        for (QString &cell : cells)
            cell = cell.trimmed();
        while (!cells.isEmpty() && cells.last().isEmpty())
            cells.removeLast();
        if (cells.size() < 3)
            continue;

        if (!headerDecided) {
            if (!rowIsNumericData(cells)) {
                table.headers = cells;
                headerDecided = true;
                continue;
            }
            headerDecided = true;
        }

        if (table.headers.isEmpty() && table.rows.isEmpty() && rowIsNumericData(cells)) {
            table.headers = {QStringLiteral("f"), QStringLiteral("re"), QStringLiteral("im")};
            table.rows.append(cells);
            continue;
        }

        table.rows.append(cells);
    }
    return table;
}

bool columnNameMatches(const QString &header, const QString &alt, bool *negativeOut)
{
    QString col = header.trimmed().toLower();
    const QChar minus = QLatin1Char('-');
    const QChar unicodeMinus = QChar(0x2212);
    if (col.startsWith(minus) || col.startsWith(unicodeMinus)) {
        if (negativeOut)
            *negativeOut = true;
        col = col.mid(1).trimmed();
    } else if (negativeOut) {
        *negativeOut = false;
    }
    return col.startsWith(alt);
}

bool detectColumns(const QStringList &headers, ColumnMap *out, QString *errorOut)
{
    out->index.clear();
    out->negative.clear();

    const QStringList frequencyAlts = {QStringLiteral("frequency"), QStringLiteral("freq"), QStringLiteral("f")};
    const QStringList imaginaryAlts = {QStringLiteral("z\""), QStringLiteral("z''"), QStringLiteral("z im"),
                                       QStringLiteral("z_im"), QStringLiteral("zim"), QStringLiteral("imaginary"),
                                       QStringLiteral("imag"), QStringLiteral("im")};
    const QStringList realAlts = {QStringLiteral("z'"), QStringLiteral("z re"), QStringLiteral("z_re"),
                                  QStringLiteral("zre"), QStringLiteral("real"), QStringLiteral("re")};
    const QStringList magnitudeAlts = {QStringLiteral("|z|"), QStringLiteral("z"), QStringLiteral("magnitude"),
                                         QStringLiteral("modulus"), QStringLiteral("mag"), QStringLiteral("mod")};
    const QStringList phaseAlts = {QStringLiteral("phase"), QStringLiteral("phz"), QStringLiteral("phi")};

    const QVector<QPair<QString, QStringList>> ordered = {
        {QStringLiteral("frequency"), frequencyAlts},
        {QStringLiteral("imaginary"), imaginaryAlts},
        {QStringLiteral("real"), realAlts},
        {QStringLiteral("magnitude"), magnitudeAlts},
        {QStringLiteral("phase"), phaseAlts},
    };

    for (int i = 0; i < headers.size(); ++i) {
        const QString &header = headers.at(i);
        for (const auto &group : ordered) {
            if (out->index.contains(group.first))
                continue;
            for (const QString &alt : group.second) {
                bool neg = false;
                if (columnNameMatches(header, alt, &neg)) {
                    out->index.insert(group.first, i);
                    out->negative.insert(group.first, neg);
                    break;
                }
            }
        }
    }

    if (out->index.size() < 3 || !out->index.contains(QStringLiteral("frequency"))) {
        if (errorOut)
            *errorOut = QStringLiteral("Could not detect frequency / impedance columns in CSV header");
        return false;
    }

    const bool hasReIm = out->index.contains(QStringLiteral("real")) && out->index.contains(QStringLiteral("imaginary"));
    const bool hasMagPhase = out->index.contains(QStringLiteral("magnitude")) && out->index.contains(QStringLiteral("phase"));
    if (!hasReIm && !hasMagPhase) {
        if (errorOut)
            *errorOut = QStringLiteral("CSV must contain Re/Im or magnitude/phase columns");
        return false;
    }
    return true;
}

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

} // namespace

QVector<EisDataSet> EisCsvParser::parseFile(const QString &path, QString *errorOut)
{
    QVector<EisDataSet> results;
    const QString text = readTextFile(path, errorOut);
    if (text.isEmpty())
        return results;

    const QFileInfo fi(path);
    const QString label = fi.completeBaseName();

    struct Attempt {
        CsvSepMode sep;
        bool europeanDecimal = false;
    };
    const Attempt attempts[] = {
        {CsvSepMode::Comma, false},
        {CsvSepMode::Semicolon, true},
        {CsvSepMode::Tab, false},
        {CsvSepMode::Whitespace, false},
    };

    QString lastErr;
    for (const Attempt &attempt : attempts) {
        CsvTable table = widenSeparator(text, attempt.sep);
        if (table.rows.isEmpty())
            continue;

        QString err;
        if (tryParseTable(table, path, label, true, &results, &err))
            return results;
        lastErr = err;
    }

    if (errorOut)
        *errorOut = lastErr.isEmpty() ? QStringLiteral("Unsupported or empty CSV file") : lastErr;
    return results;
}

} // namespace Ms
