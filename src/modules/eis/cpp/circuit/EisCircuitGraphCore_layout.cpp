#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

#include "EisElementRegistry.h"

#include <algorithm>

#include <utility>


namespace Ms {
using namespace EisGraphDetail;

int EisCircuitGraphCore::generateNodesFromCdcAst(const EisCdcAst &root)
{
    QVector<CdcLayoutInput> input = buildCdcInputStack(root);
    if (input.isEmpty())
        return 1;

    QVector<CdcLayoutInput> elementStack;
    QStringList symbolStack;
    QVector<NodeStackSlot> nodeStack = {NodeStackSlot::single(kWeId)};

    const auto gridPos = [this](int x, int y) {
        return QPointF(kXOffset + x * kXStep, kYOffset + y * kYStep);
    };
    const auto isDummyNode = [this](int id) {
        const Node *n = findNode(id);
        return n && n->kind == NodeKind::Dummy;
    };
    const auto elementStackIs = [&](int indexFromEnd, EisCdcAstKind kind) {
        const int idx = elementStack.size() - indexFromEnd;
        return idx >= 0 && idx < elementStack.size() && elementStack.at(idx).isConnection
               && elementStack.at(idx).connKind == kind;
    };

    const auto addLayoutNodeAt = [&](const CdcLayoutInput &layoutItem, int x, int y) {
        if (!layoutItem.containerInnerCdc.isEmpty()) {
            const QPointF pos = gridPos(x, y);
            const int id = addNodeInternal(NodeKind::Container, QStringLiteral("Ctr"),
                                           QStringLiteral("Ctr"), pos.x(), pos.y());
            if (Node *n = findNode(id))
                n->innerCdc = layoutItem.containerInnerCdc;
            return id;
        }
        const EisCdcAst &ast = layoutItem.element;
        EisElementRegistry::ElementDef def;
        if (EisElementRegistry::instance().lookup(ast.element, &def) && def.isContainer) {
            const QString sym = ast.element;
            const QString lbl =
                def.category == QLatin1String("user") ? sym : QStringLiteral("Ctr");
            const QString nodeSym =
                def.category == QLatin1String("user") ? sym : QStringLiteral("Ctr");
            const QPointF pos = gridPos(x, y);
            const int id = addNodeInternal(NodeKind::Container, lbl, nodeSym, pos.x(), pos.y());
            if (Node *n = findNode(id)) {
                n->innerCdc = def.innerCdc;
                n->extendedSuffix = ast.extendedSuffix;
            }
            return id;
        }
        const QPointF pos = gridPos(x, y);
        const int id =
            addNodeInternal(NodeKind::Element, ast.element, ast.element, pos.x(), pos.y());
        if (Node *n = findNode(id))
            n->extendedSuffix = ast.extendedSuffix;
        return id;
    };

    const auto addDummyAt = [&](int x, int y) {
        const QPointF pos = gridPos(x, y);
        return addNodeInternal(NodeKind::Dummy, QString(), QString(), pos.x(), pos.y());
    };

    std::function<CdcLayoutInput()> popInput;
    std::function<QPair<int, int>(const CdcLayoutInput &, int, int)> processSeriesElement;
    std::function<QPair<int, int>(int, int)> processSeriesDummy;
    std::function<QPair<int, int>(int, int, int)> processSeries;
    std::function<QPair<int, int>(const CdcLayoutInput &, int, int)> processParallelElement;
    std::function<QPair<int, int>(int, int)> processParallelDummy;
    std::function<QPair<int, int>(int, int, int)> processParallel;

    popInput = [&]() {
        CdcLayoutInput item = input.takeFirst();
        symbolStack.append(item.symbol);
        elementStack.append(item);
        return item;
    };

    processSeriesElement = [&](const CdcLayoutInput &item, int x, int y) {
        const int nodeId = addLayoutNodeAt(item, x, y);
        if (nodeStack.last().isList) {
            if (elementStack.size() > 2 && elementStackIs(3, EisCdcAstKind::Parallel)) {
                if (symbolStack.size() >= 2
                    && symbolStack.at(symbolStack.size() - 2) == QLatin1String(")")) {
                    const QVector<int> ends = nodeStack.takeLast().listIds;
                    for (int otherId : ends)
                        linkNodes(otherId, nodeId);
                } else {
                    int otherId = 0;
                    const NodeStackSlot &prev = nodeStack.at(nodeStack.size() - 2);
                    if (prev.nodeId == kWeId || isDummyNode(prev.nodeId)
                        || (!prev.isList && nodeStack.last().isList)) {
                        otherId = prev.nodeId;
                    } else {
                        otherId = nodeStack.at(nodeStack.size() - 2).nodeId;
                        nodeStack.remove(nodeStack.size() - 2);
                    }
                    linkNodes(otherId, nodeId);
                }
            } else {
                const QVector<int> ends = nodeStack.takeLast().listIds;
                for (int otherId : ends)
                    linkNodes(otherId, nodeId);
            }
        } else {
            int otherId = 0;
            if (nodeStack.last().nodeId == kWeId)
                otherId = kWeId;
            else
                otherId = nodeStack.takeLast().nodeId;
            linkNodes(otherId, nodeId);
        }

        nodeStack.append(NodeStackSlot::single(nodeId));
        elementStack.pop_back();
        return QPair<int, int>{1, 0};
    };

    processSeriesDummy = [&](int x, int y) {
        if (!elementStack.isEmpty() && elementStackIs(1, EisCdcAstKind::Parallel)
            && nodeStack.last().isList && symbolStack.size() >= 2
            && symbolStack.at(symbolStack.size() - 2) == QLatin1String(")")
            && symbolStack.last() == QLatin1String("]")) {
            const int dummyId = addDummyAt(x, y);
            const QVector<int> ends = nodeStack.takeLast().listIds;
            for (int otherId : ends)
                linkNodes(otherId, dummyId);
            nodeStack.append(NodeStackSlot::single(dummyId));
            return QPair<int, int>{1, 0};
        }
        return QPair<int, int>{0, 0};
    };

    const auto mergeParallelListEndsToDummy = [&](int x, int y) -> int {
        if (nodeStack.isEmpty() || !nodeStack.last().isList)
            return 0;
        const int dummyId = addDummyAt(x, y);
        const QVector<int> ends = nodeStack.takeLast().listIds;
        for (int otherId : ends)
            linkNodes(otherId, dummyId);
        nodeStack.append(NodeStackSlot::single(dummyId));
        return 1;
    };

    processParallelElement = [&](const CdcLayoutInput &item, int x, int y) {
        // DearEIS: fork must come from a single node, never from a parallel-end list (nodeId=0).
        if (nodeStack.size() >= 2 && nodeStack.at(nodeStack.size() - 2).isList)
            mergeParallelListEndsToDummy(x, y);

        const int nodeId = addLayoutNodeAt(item, x, y);
        const int fromId = nodeStack.at(nodeStack.size() - 2).nodeId;
        linkNodes(fromId, nodeId);
        nodeStack.last().listIds.append(nodeId);
        elementStack.pop_back();
        return QPair<int, int>{1, 1};
    };

    processParallelDummy = [&](int x, int y) {
        // DearEIS process_parallel_dummy: nested […](…) inside parallel.
        if (!nodeStack.last().isList)
            return QPair<int, int>{0, 0};

        if (elementStack.size() > 2 && elementStackIs(2, EisCdcAstKind::Series)) {
            const int dummyId = addDummyAt(x, y);
            if (symbolStack.size() >= 2 && symbolStack.at(symbolStack.size() - 2) == QLatin1String("[")
                && symbolStack.last() == QLatin1String("(")) {
                const int fromId = nodeStack.at(nodeStack.size() - 2).nodeId;
                linkNodes(fromId, dummyId);
            } else {
                const QVector<int> ends = nodeStack.takeLast().listIds;
                for (int otherId : ends)
                    linkNodes(otherId, dummyId);
            }
            nodeStack.append(NodeStackSlot::single(dummyId));
            return QPair<int, int>{1, 0};
        }

        return QPair<int, int>{0, 0};
    };

    processParallel = [&](int connToken, int x, int y) {
        int width = 0;
        int height = 0;
        int dummyWidth = 0;

        // R(RQ)(RQ): )( — merge first parallel outputs before forking the next group.
        if (nodeStack.last().isList && symbolStack.size() >= 2
            && symbolStack.at(symbolStack.size() - 2) == QLatin1String(")")
            && symbolStack.last() == QLatin1String("(")) {
            dummyWidth = mergeParallelListEndsToDummy(x, y);
        } else {
            const auto dummyWh = processParallelDummy(x, y);
            dummyWidth = dummyWh.first;
        }

        nodeStack.append(NodeStackSlot::branchList());
        CdcLayoutInput item = popInput();
        while (!(item.isConnection && item.connKind == EisCdcAstKind::Parallel
                 && item.connToken == connToken)) {
            if (item.isConnection && item.connKind == EisCdcAstKind::Series) {
                const auto wh = processSeries(item.connToken, x + dummyWidth, y + height);
                width = qMax(width, wh.first);
                height += wh.second;
            } else if (item.isConnection && item.connKind == EisCdcAstKind::Parallel) {
                const auto wh = processParallel(item.connToken, x + dummyWidth, y + height);
                width = qMax(width, wh.first);
                height += wh.second;
            } else {
                const auto wh = processParallelElement(item, x + dummyWidth, y + height);
                width = qMax(width, wh.first);
                height += wh.second;
            }
            if (input.isEmpty())
                break;
            item = popInput();
        }

        elementStack.pop_back();
        elementStack.pop_back();

        if (nodeStack.size() > 1 && !nodeStack.at(nodeStack.size() - 2).isList
            && nodeStack.at(nodeStack.size() - 2).nodeId != kWeId)
            nodeStack.remove(nodeStack.size() - 2);

        return QPair<int, int>{qMax(1, width + dummyWidth), qMax(1, height)};
    };

    processSeries = [&](int connToken, int x, int y) {
        int width = 0;
        int height = 0;
        CdcLayoutInput item = popInput();
        while (!(item.isConnection && item.connKind == EisCdcAstKind::Series
                 && item.connToken == connToken)) {
            if (item.isConnection && item.connKind == EisCdcAstKind::Series) {
                const auto wh = processSeries(item.connToken, x + width, y);
                width += wh.first;
                height = qMax(height, wh.second);
            } else if (item.isConnection && item.connKind == EisCdcAstKind::Parallel) {
                const auto wh = processParallel(item.connToken, x + width, y);
                width += wh.first;
                height = qMax(height, wh.second);
            } else {
                const auto wh = processSeriesElement(item, x + width, y);
                width += wh.first;
            }
            if (input.isEmpty())
                break;
            item = popInput();
        }

        elementStack.pop_back();
        elementStack.pop_back();

        const auto dummyWh = processSeriesDummy(x + width, y);
        width += dummyWh.first;

        if (nodeStack.size() > 1 && nodeStack.at(nodeStack.size() - 2).isList) {
            nodeStack[nodeStack.size() - 2].listIds.append(nodeStack.last().nodeId);
            nodeStack.pop_back();
        }

        return QPair<int, int>{qMax(1, width), qMax(1, height)};
    };

    CdcLayoutInput first = popInput();
    if (!(first.symbol == QLatin1String("[") && first.isConnection
          && first.connKind == EisCdcAstKind::Series))
        return 1;

    const int width = processSeries(first.connToken, 1, 0).first;

    if (nodeStack.isEmpty() || nodeStack.first().nodeId != kWeId)
        return width;
    nodeStack.removeFirst();
    if (nodeStack.size() != 1)
        return width;

    const NodeStackSlot &tail = nodeStack.last();
    if (tail.isList) {
        for (int id : tail.listIds)
            linkNodes(id, kCeReId);
    } else {
        linkNodes(tail.nodeId, kCeReId);
    }

    if (Node *ce = findNode(kCeReId))
        ce->pos = gridPos(width + 1, 0);

    return width;
}

} // namespace Ms
