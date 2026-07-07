#pragma once

#include "EisCdcAst.h"
#include "EisCircuitGraphCore.h"

#include <QHash>
#include <QList>
#include <QString>

namespace Ms {
namespace EisGraphDetail {

QList<int> orderedOutputIds(const EisCircuitGraphCore::Node &node);
bool isPassthroughDummy(const EisCircuitGraphCore::Node *node);

/** DearEIS / pyimpspec: display name is {symbol}_{index} or {symbol}_{userLabel}. */
inline QString formatElementDisplayLabel(const QString &symbol, const QString &userLabel, int index)
{
    const QString suffix = userLabel.isEmpty() ? QString::number(index) : userLabel;
    return symbol + QLatin1Char('_') + suffix;
}

inline void assignElementDisplayLabel(EisCircuitGraphCore::Node *node, QHash<QString, int> *counters)
{
    if (!node || !counters)
        return;
    QString sym = node->symbol;
    if (sym.isEmpty())
        sym = node->label;
    if (sym.isEmpty() || sym == QLatin1String("Ctr") || sym == QLatin1String("Dummy"))
        return;
    const int idx = ++(*counters)[sym];
    node->label = formatElementDisplayLabel(sym, node->userLabel, idx);
}

void closeBracketedParallelBranch(QStringList &stack, int stackLen);
EisCdcAst expandCompositeShorthand(const EisCdcAst &ast);
EisCdcAst unwrapSingletonParallel(const EisCdcAst &ast);
QString collapseParallelCompositeTokens(QString cdc);
QString canonicalInnerCdc(QString inner);
bool userContainerToken(const EisCircuitGraphCore::Node *node, QString *tokenOut);

struct CdcLayoutInput {
    QString symbol;
    bool isConnection = false;
    EisCdcAstKind connKind = EisCdcAstKind::Series;
    int connToken = 0;
    EisCdcAst element;
    QString containerInnerCdc;
};

struct NodeStackSlot {
    bool isList = false;
    int nodeId = 0;
    QVector<int> listIds;

    static NodeStackSlot single(int id)
    {
        NodeStackSlot slot;
        slot.nodeId = id;
        return slot;
    }

    static NodeStackSlot branchList() { return NodeStackSlot{true, 0, {}}; }
};

QVector<CdcLayoutInput> buildCdcInputStack(const EisCdcAst &root);

} // namespace EisGraphDetail
} // namespace Ms
