#include "EisCdcAst.h"
#include "EisCdcAstInternal.h"

#include "EisElementRegistry.h"

#include <algorithm>

using namespace Ms::EisCdcDetail;


namespace Ms {


bool isBuiltinElementSymbol(const QString &symbol)
{
    if (symbol == QLatin1String("RQ") || symbol == QLatin1String("RL"))
        return true;
    return EisElementRegistry::instance().isKnownSymbol(symbol);
}

QString astToBasicCdc(const EisCdcAst &ast)
{
    if (ast.children.isEmpty() && ast.element.isEmpty())
        return QStringLiteral("[]");

    if (ast.kind == EisCdcAstKind::Element)
        return ast.element;

    if (ast.kind == EisCdcAstKind::Series) {
        QString body;
        for (const EisCdcAst &child : ast.children)
            body += astToBasicCdc(child);
        return QLatin1Char('[') + body + QLatin1Char(']');
    }

    QString body;
    for (const EisCdcAst &child : ast.children)
        body += astToBasicCdc(child);
    return QLatin1Char('(') + body + QLatin1Char(')');
}

QString normalizeCdcString(QString cdc)
{
    cdc = cdc.trimmed();
    cdc.remove(QLatin1Char(' '));
    if (cdc.isEmpty())
        return cdc;
    if (!cdc.startsWith(QLatin1Char('[')))
        cdc = QLatin1Char('[') + cdc + QLatin1Char(']');
    return cdc;
}

EisCdcAst parseCdcAstTree(const QString &cdc, QString *errorOut)
{
    const QString trimmed = cdc.trimmed();
    if (trimmed.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("CDC is empty");
        return {};
    }

    const QString normalized = normalizeCdcString(cdc);
    if (normalized == QLatin1String("[]") || normalized == QLatin1String("[()]")) {
        if (errorOut)
            errorOut->clear();
        return {};
    }

    if (!bracketsBalanced(normalized)) {
        if (errorOut)
            *errorOut = QStringLiteral("Unbalanced brackets in CDC");
        return {};
    }

    int index = 0;
    const QString &s = normalized;
    if (s.startsWith(QLatin1Char('[')))
        ++index;
    const EisCdcAst ast = parseSeriesBody(s, &index);
    if (ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Unable to parse circuit CDC");
        return {};
    }
    if (index < s.size()) {
        if (errorOut)
            *errorOut = QStringLiteral("Unexpected trailing characters in CDC");
        return {};
    }
    if (!validateAstElements(ast, errorOut))
        return {};
    if (errorOut)
        errorOut->clear();
    return ast;
}

} // namespace Ms
