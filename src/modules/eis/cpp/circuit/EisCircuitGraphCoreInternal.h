#pragma once

#include "EisCdcAst.h"
#include "EisCircuitGraphCore.h"

#include <QList>
#include <QString>

namespace Ms {
namespace EisGraphDetail {

QList<int> orderedOutputIds(const EisCircuitGraphCore::Node &node);
bool isPassthroughDummy(const EisCircuitGraphCore::Node *node);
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
