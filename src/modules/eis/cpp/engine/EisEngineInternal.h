#pragma once

#include "EisDataSet.h"

#include <QFileInfo>
#include <QString>
#include <QStringList>
#include <QVector>

namespace Ms {
namespace EisEngineDetail {

bool isIviumSpectrumPath(const QFileInfo &fi);
bool isCsvSpectrumPath(const QFileInfo &fi);
double parseLocaleDouble(const QString &text, bool *okOut = nullptr);
QVector<EisDataSet> parseIviumIdsFile(const QString &path, QString *errorOut);
double parseCdcScalar(const QString &cdc, const QString &pattern, double fallback);

} // namespace EisEngineDetail
} // namespace Ms
