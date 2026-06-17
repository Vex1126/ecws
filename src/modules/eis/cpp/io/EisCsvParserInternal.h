#pragma once

#include "EisDataSet.h"

#include <QHash>
#include <QString>
#include <QStringList>
#include <QVector>

namespace Ms {
namespace EisCsvDetail {

enum class CsvSepMode { Comma, Semicolon, Tab, Whitespace };

struct CsvTable {
    QStringList headers;
    QList<QStringList> rows;
};

struct ColumnMap {
    QHash<QString, int> index;
    QHash<QString, bool> negative;
};

double parseLocaleDouble(const QString &text, bool *okOut = nullptr);
QString readTextFile(const QString &path, QString *errorOut);
QStringList splitLine(const QString &line, CsvSepMode mode);
bool rowIsNumericData(const QStringList &cells);
CsvTable parseTextTable(const QString &text, CsvSepMode mode, bool hasHeader);
bool detectColumns(const QStringList &headers, ColumnMap *out, QString *errorOut);
bool extractSpectrum(const CsvTable &table, const ColumnMap &cols, bool phaseInDegrees,
                     QVector<double> *freq, QVector<double> *re, QVector<double> *im, QString *errorOut);
QVector<EisDataSet> splitSweeps(const QVector<double> &freq, const QVector<double> &re,
                                const QVector<double> &im, const QString &label, const QString &path,
                                QString *errorOut);
bool tryParseTable(const CsvTable &table, const QString &path, const QString &label, bool phaseInDegrees,
                   QVector<EisDataSet> *results, QString *errorOut);
CsvTable widenSeparator(const QString &text, CsvSepMode primary);

} // namespace EisCsvDetail
} // namespace Ms
