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
QVariantMap fitMapForProject(const EisFitJobResult &result, const EisDataSet *sourceData = nullptr);
QVariantList parameterRowsFromFitMap(const QVariantMap &fit);
QString fitValidityWarning(const EisProject &project, const QString &dataUuid, const QString &fitUuid);
QVariantMap maskMapFromDataSet(const EisDataSet &ds);
QString uniqueDataSetLabel(QString label, const QVector<EisDataSet> &existing);

} // namespace EisServiceDetail
} // namespace Ms
