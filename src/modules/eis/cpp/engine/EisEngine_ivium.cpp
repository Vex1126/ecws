#include "EisEngineInternal.h"

#include "EisDataSet.h"

#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>

#include <algorithm>

namespace Ms {

namespace EisEngineDetail {

bool isIviumSpectrumPath(const QFileInfo &fi)
{
    const QString ext = fi.suffix().toLower();
    return ext == QStringLiteral("idf") || ext == QStringLiteral("ids");
}

bool isCsvSpectrumPath(const QFileInfo &fi)
{
    const QString ext = fi.suffix().toLower();
    return ext == QStringLiteral("csv") || ext == QStringLiteral("txt")
           || ext == QStringLiteral("tsv") || ext == QStringLiteral("dat")
           || ext == QStringLiteral("mpt") || ext == QStringLiteral("dta")
           || ext == QStringLiteral("z") || ext == QStringLiteral("par");
}

bool isPrintableLatin1Char(char c)
{
    return (c >= 32 && c < 127) || c == '\n' || c == '\r' || c == '\t';
}

double parseLocaleDouble(const QString &text, bool *okOut)
{
    QString s = text.trimmed();
    if (s.contains(QLatin1Char(',')) && !s.contains(QLatin1Char('.')))
        s.replace(QLatin1Char(','), QLatin1Char('.'));
    return s.toDouble(okOut);
}

QString latin1PrintableContent(const QByteArray &raw)
{
    QString out;
    out.reserve(raw.size());
    for (char c : raw) {
        if (isPrintableLatin1Char(c))
            out.append(QLatin1Char(c));
    }
    return out;
}

QStringList nonEmptyLines(const QString &content)
{
    QStringList out;
    const QStringList lines = content.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    out.reserve(lines.size());
    for (QString line : lines) {
        line = line.trimmed();
        if (!line.isEmpty())
            out.append(line);
    }
    return out;
}

bool parseIviumPrimaryData(int numFreq, QStringList *lines, QVector<double> *re, QVector<double> *im,
                           QVector<double> *freq, QString *errorOut)
{
    if (lines->size() < numFreq) {
        if (errorOut)
            *errorOut = QStringLiteral("Ivium file: not enough primary_data lines");
        return false;
    }
    re->clear();
    im->clear();
    freq->clear();
    re->reserve(numFreq);
    im->reserve(numFreq);
    freq->reserve(numFreq);

    while (!lines->isEmpty() && re->size() < numFreq) {
        const QString line = lines->takeFirst();
        const QStringList values = line.split(QRegularExpression(QStringLiteral("\\s+")),
                                            Qt::SkipEmptyParts);
        if (values.size() != 3) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: expected 3 values per line");
            return false;
        }
        bool okRe = false, okIm = false, okF = false;
        const double rev = parseLocaleDouble(values[0], &okRe);
        const double imv = parseLocaleDouble(values[1], &okIm);
        const double fv = parseLocaleDouble(values[2], &okF);
        if (!okRe || !okIm || !okF) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: invalid numeric data");
            return false;
        }
        re->append(rev);
        im->append(imv);
        freq->append(fv);
    }
    if (re->size() != numFreq) {
        if (errorOut)
            *errorOut = QStringLiteral("Ivium file: expected %1 frequency points").arg(numFreq);
        return false;
    }
    return true;
}

QVector<EisDataSet> parseIviumIdsFile(const QString &path, QString *errorOut)
{
    QVector<EisDataSet> results;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        if (errorOut)
            *errorOut = QStringLiteral("Cannot open: %1").arg(path);
        return results;
    }
    const QString content = latin1PrintableContent(file.readAll());
    file.close();

    QStringList lines = nonEmptyLines(content);
    const QFileInfo fi(path);
    const QString defaultLabel = fi.completeBaseName();

    while (!lines.isEmpty()) {
        QString titleLine;
        while (!lines.isEmpty()) {
            titleLine = lines.takeFirst();
            if (titleLine.startsWith(QStringLiteral("Title=")))
                break;
        }
        if (lines.isEmpty() && !titleLine.startsWith(QStringLiteral("Title=")))
            break;

        QString label = titleLine.startsWith(QStringLiteral("Title=")) ? titleLine.mid(6).trimmed()
                                                                      : QString();

        bool foundPrimary = false;
        while (!lines.isEmpty()) {
            const QString line = lines.takeFirst();
            if (line.contains(QStringLiteral("primary_data"))) {
                foundPrimary = true;
                break;
            }
        }
        if (!foundPrimary) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: primary_data section not found");
            return results;
        }
        if (lines.isEmpty()) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: truncated primary_data header");
            return results;
        }

        bool okCols = false, okFreq = false;
        const int numColumns = lines.takeFirst().toInt(&okCols);
        if (!okCols || numColumns != 3) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: expected 3 columns");
            return results;
        }
        if (lines.isEmpty()) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: missing frequency count");
            return results;
        }
        const int numFreq = lines.takeFirst().toInt(&okFreq);
        if (!okFreq || numFreq < 1) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: invalid frequency count");
            return results;
        }

        QVector<double> re, im, freq;
        if (!parseIviumPrimaryData(numFreq, &lines, &re, &im, &freq, errorOut))
            return results;

        if (label.isEmpty())
            label = defaultLabel;

        QString uniqueLabel = label;
        int duplicate = 2;
        while (std::any_of(results.cbegin(), results.cend(),
                          [&](const EisDataSet &ds) { return ds.label == uniqueLabel; })) {
            uniqueLabel = QStringLiteral("%1 (%2)").arg(label).arg(duplicate++);
        }

        results.append(EisDataSet::fromSpectrumArrays(freq, re, im, uniqueLabel, path));
    }

    if (results.isEmpty()) {
        if (errorOut && errorOut->isEmpty())
            *errorOut = QStringLiteral("Ivium file: no data sets found");
        return results;
    }
    if (!lines.isEmpty() && errorOut)
        *errorOut = QStringLiteral("Ivium file: %1 unparsed lines remain").arg(lines.size());
    return results;
}

double parseCdcScalar(const QString &cdc, const QString &pattern, double fallback)
{
    const QRegularExpression re(pattern);
    const auto m = re.match(cdc);
    if (m.hasMatch())
        return m.captured(1).toDouble();
    return fallback;
}


} // namespace EisEngineDetail

} // namespace Ms
