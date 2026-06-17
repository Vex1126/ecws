#include "EisCsvParserInternal.h"

#include <QFile>
#include <QRegularExpression>


namespace Ms {

namespace EisCsvDetail {

double parseLocaleDouble(const QString &text, bool *okOut)
{
    QString s = text.trimmed();
    if (s.contains(QLatin1Char(',')) && !s.contains(QLatin1Char('.')))
        s.replace(QLatin1Char(','), QLatin1Char('.'));
    return s.toDouble(okOut);
}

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

} // namespace EisCsvDetail

} // namespace Ms
