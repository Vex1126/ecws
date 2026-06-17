#pragma once

#include "EisService.h"
#include "EisTypes.h"
#include "EisDataSet.h"

#include <QVariantMap>

namespace Ms {
namespace EisServiceDetail {

bool applicationHasGui();
bool autotestUseRealCircuitParser();
QVariantMap autotestStubCircuitLayout();
QVariantMap circuitLayoutFromCdc(const QString &cdc);
EisFitJobResult runFitJob(const EisDataSet &dataCopy, const EisFitSettingsDto &fitDto, int numProcs);
QVariantMap fitMapForProject(const EisFitJobResult &result);
QVariantList parameterRowsFromFitMap(const QVariantMap &fit);
QString uniqueDataSetLabel(QString label, const QVector<EisDataSet> &existing);

} // namespace EisServiceDetail
} // namespace Ms
