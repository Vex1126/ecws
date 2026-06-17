#pragma once

#include "EisCdcAst.h"

#include <QString>

namespace Ms {
namespace EisCdcDetail {

void skipExtendedParameterBlock(const QString &s, int *index);
QString readElementToken(const QString &s, int *index, QString *extendedSuffixOut = nullptr);
bool validateAstElements(const EisCdcAst &node, QString *errorOut);
bool bracketsBalanced(const QString &s);
EisCdcAst parseParallel(const QString &s, int *index);
EisCdcAst parseOneParallelGroup(const QString &s, int *index);
EisCdcAst parseSeriesBody(const QString &s, int *index);
EisCdcAst parseElementOrGroup(const QString &s, int *index);

} // namespace EisCdcDetail
} // namespace Ms
