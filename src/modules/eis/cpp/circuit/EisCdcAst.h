#pragma once

#include <QString>
#include <QVector>

namespace Ms {

enum class EisCdcAstKind { Element, Series, Parallel };

struct EisCdcAst {
    EisCdcAstKind kind = EisCdcAstKind::Element;
    QString element;
    /** Trailing `{...}` block from extended CDC, empty for basic-only symbols. */
    QString extendedSuffix;
    QVector<EisCdcAst> children;
};

QString normalizeCdcString(QString cdc);
bool isBuiltinElementSymbol(const QString &symbol);
QString astToBasicCdc(const EisCdcAst &ast);
EisCdcAst parseCdcAstTree(const QString &cdc, QString *errorOut = nullptr);

} // namespace Ms
