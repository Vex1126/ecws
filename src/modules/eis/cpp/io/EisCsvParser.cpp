#include "EisCsvParser.h"
#include "EisCsvParserInternal.h"

#include <QFileInfo>

using namespace Ms::EisCsvDetail;


namespace Ms {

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
