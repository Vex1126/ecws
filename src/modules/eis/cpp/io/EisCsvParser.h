#pragma once

#include "EisDataSet.h"

#include <QString>
#include <QVector>

namespace Ms {

/** pyimpspec parse_csv + dataframe_to_data_sets (DearEIS load_data_set_files). */
class EisCsvParser
{
public:
    static QVector<EisDataSet> parseFile(const QString &path, QString *errorOut = nullptr);
};

} // namespace Ms
