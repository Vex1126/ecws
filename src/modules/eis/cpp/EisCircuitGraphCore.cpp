#include "EisCircuitGraphCore.h"

#include "EisElementRegistry.h"

#include <QRegularExpression>

#include <algorithm>
#include <functional>

#include <utility>

namespace Ms {

namespace {

QList<int> orderedOutputIds(const EisCircuitGraphCore::Node &node)
{
    if (!node.outputOrder.isEmpty())
        return node.outputOrder;
    QList<int> keys = node.outputs.keys();
    std::sort(keys.begin(), keys.end());
    return keys;
}

bool isPassthroughDummy(const EisCircuitGraphCore::Node *node)
{
    return node && node->kind == EisCircuitGraphCore::NodeKind::Dummy
           && node->inputs.size() == 1 && node->outputs.size() == 1;
}

void closeBracketedParallelBranch(QStringList &stack, int stackLen)
{
    if (stack.size() > stackLen + 1)
        stack.append(QStringLiteral("]"));
    else if (stack.size() >= 2)
        stack.removeAt(stack.size() - 2);
}

/** RQ / RL are pyimpspec shorthand for parallel (R||Q) and (R||L), not atomic nodes. */
EisCdcAst expandCompositeShorthand(const EisCdcAst &ast)
{
    if (ast.kind == EisCdcAstKind::Element) {
        if (ast.element == QLatin1String("RQ")) {
            EisCdcAst r;
            r.kind = EisCdcAstKind::Element;
            r.element = QStringLiteral("R");
            EisCdcAst q;
            q.kind = EisCdcAstKind::Element;
            q.element = QStringLiteral("Q");
            return EisCdcAst{EisCdcAstKind::Parallel, {}, {}, {r, q}};
        }
        if (ast.element == QLatin1String("RL")) {
            EisCdcAst r;
            r.kind = EisCdcAstKind::Element;
            r.element = QStringLiteral("R");
            EisCdcAst l;
            l.kind = EisCdcAstKind::Element;
            l.element = QStringLiteral("L");
            return EisCdcAst{EisCdcAstKind::Parallel, {}, {}, {r, l}};
        }
        return ast;
    }

    EisCdcAst out = ast;
    out.children.clear();
    for (const EisCdcAst &child : ast.children)
        out.children.append(expandCompositeShorthand(child));
    return out;
}

EisCdcAst unwrapSingletonParallel(const EisCdcAst &ast)
{
    EisCdcAst node = ast;
    while (node.kind == EisCdcAstKind::Parallel && node.children.size() == 1)
        node = node.children.front();
    return node;
}

QString collapseParallelCompositeTokens(QString cdc)
{
    const struct {
        QLatin1String from;
        QLatin1String to;
    } pairs[] = {{QLatin1String("(R)(Q)"), QLatin1String("(RQ)")},
                 {QLatin1String("(R)(L)"), QLatin1String("(RL)")}};
    for (const auto &pair : pairs) {
        int pos = 0;
        while ((pos = cdc.indexOf(pair.from, pos)) >= 0) {
            cdc.replace(pos, pair.from.size(), pair.to);
            pos += pair.to.size();
        }
    }

    // Series shorthand: R{…}W → RW{…}, R{…}L → RL{…} (DearEIS basic CDC, appendix B G12).
    static const QRegularExpression kSeriesRw(
        QStringLiteral("R(\\{[^}]*\\})?W(?!o|s)"));
    static const QRegularExpression kSeriesRl(QStringLiteral("R(\\{[^}]*\\})?L(?!a|s)"));
    cdc.replace(kSeriesRw, QStringLiteral("RW\\1"));
    cdc.replace(kSeriesRl, QStringLiteral("RL\\1"));

    return cdc;
}

QString canonicalInnerCdc(QString inner)
{
    inner = inner.trimmed();
    if (inner.isEmpty())
        return QStringLiteral("[]");
    if (!inner.startsWith(QLatin1Char('[')))
        inner = QLatin1Char('[') + inner + QLatin1Char(']');
    return normalizeCdcString(inner);
}

bool userContainerToken(const EisCircuitGraphCore::Node *node, QString *tokenOut)
{
    if (!node || node->kind != EisCircuitGraphCore::NodeKind::Container)
        return false;
    QString candidate = node->symbol;
    if (candidate.isEmpty() || candidate == QLatin1String("Ctr"))
        candidate = node->label;
    if (candidate.isEmpty() || candidate == QLatin1String("Ctr"))
        return false;
    EisElementRegistry::ElementDef def;
    if (!EisElementRegistry::instance().lookup(candidate, &def))
        return false;
    if (def.category != QLatin1String("user") || !def.isContainer)
        return false;
    if (canonicalInnerCdc(node->innerCdc) != canonicalInnerCdc(def.innerCdc))
        return false;
    if (tokenOut)
        *tokenOut = candidate + node->extendedSuffix;
    return true;
}

} // namespace

void EisCircuitGraphCore::clear()
{
    m_nodes.clear();
    m_nextElementId = 1;
    m_nextDummyId = -2;
    m_graphEdited = false;
}

void EisCircuitGraphCore::markGraphEdited()
{
    m_graphEdited = true;
}

void EisCircuitGraphCore::setNodeLabel(int nodeId, const QString &label)
{
    if (Node *n = findNode(nodeId)) {
        n->label = label;
        markGraphEdited();
    }
}

void EisCircuitGraphCore::initTerminals()
{
    Node we;
    we.id = kWeId;
    we.label = QStringLiteral("WE");
    we.kind = NodeKind::We;
    we.pos = QPointF(kXOffset, kYOffset);
    m_nodes.append(we);

    Node ce;
    ce.id = kCeReId;
    ce.label = QStringLiteral("CE+RE");
    ce.kind = NodeKind::CeRe;
    ce.pos = QPointF(kXOffset + kXStep * 3, kYOffset);
    m_nodes.append(ce);
}

EisCircuitGraphCore::Node *EisCircuitGraphCore::findNode(int id)
{
    for (Node &n : m_nodes) {
        if (n.id == id)
            return &n;
    }
    return nullptr;
}

const EisCircuitGraphCore::Node *EisCircuitGraphCore::findNode(int id) const
{
    for (const Node &n : m_nodes) {
        if (n.id == id)
            return &n;
    }
    return nullptr;
}

int EisCircuitGraphCore::addNodeInternal(NodeKind kind, const QString &label, const QString &symbol,
                                         qreal x, qreal y)
{
    Node node;
    if (kind == NodeKind::Dummy) {
        // DearEIS add_dummy_node: element=None, label="Dummy"
        node.id = m_nextDummyId--;
        node.label = QStringLiteral("Dummy");
        node.symbol = QString();
        node.kind = NodeKind::Dummy;
    } else if (kind == NodeKind::Container) {
        node.id = m_nextElementId++;
        node.label = label.isEmpty() ? QStringLiteral("Ctr") : label;
        node.symbol = symbol.isEmpty() ? QStringLiteral("Ctr") : symbol;
        node.kind = NodeKind::Container;
        node.innerCdc = QStringLiteral("R");
    } else {
        node.id = m_nextElementId++;
        node.label = label;
        node.symbol = symbol;
        node.kind = NodeKind::Element;
    }
    node.pos = QPointF(x, y);
    m_nodes.append(node);
    return node.id;
}

void EisCircuitGraphCore::linkNodes(int fromId, int toId)
{
    if (fromId == toId)
        return;
    Node *from = findNode(fromId);
    Node *to = findNode(toId);
    if (!from || !to)
        return;
    from->outputs.insert(toId, 1);
    if (!from->outputOrder.contains(toId))
        from->outputOrder.append(toId);
    to->inputs.insert(fromId, 1);
}

void EisCircuitGraphCore::unlinkNodes(int fromId, int toId)
{
    if (Node *from = findNode(fromId)) {
        from->outputs.remove(toId);
        from->outputOrder.removeAll(toId);
    }
    if (Node *to = findNode(toId))
        to->inputs.remove(fromId);
}

void EisCircuitGraphCore::autoWireSingleSeriesElement(int middleNodeId)
{
    Node *mid = findNode(middleNodeId);
    if (!mid || mid->kind == NodeKind::We || mid->kind == NodeKind::CeRe || mid->kind == NodeKind::Dummy)
        return;
    if (!mid->inputs.isEmpty() || !mid->outputs.isEmpty())
        return;

    int elementCount = 0;
    for (const Node &n : m_nodes) {
        if (n.kind == NodeKind::Element || n.kind == NodeKind::Container)
            ++elementCount;
    }
    if (elementCount != 1)
        return;

    const Node *we = findNode(kWeId);
    const Node *ce = findNode(kCeReId);
    if (!we || !ce)
        return;

    if (we->outputs.contains(kCeReId))
        unlinkNodes(kWeId, kCeReId);
    if (!we->outputs.isEmpty() || !ce->inputs.isEmpty())
        return;

    linkNodes(kWeId, middleNodeId);
    linkNodes(middleNodeId, kCeReId);
}

namespace {

struct CdcLayoutInput {
    QString symbol;
    bool isConnection = false;
    EisCdcAstKind connKind = EisCdcAstKind::Series;
    int connToken = 0;
    EisCdcAst element;
    /** Parenthesized subcircuit (…[RC]…) as parallel member → Container node (DearEIS appendix C). */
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

void appendAstToInputStack(const EisCdcAst &ast, QVector<CdcLayoutInput> &out, int &tokenSeq);

/** Emit parallel member AST nodes (flatten RQ/RL shorthand — matches pyimpspec circuit.to_stack). */
void appendParallelMemberStack(const EisCdcAst &ast, QVector<CdcLayoutInput> &out, int &tokenSeq,
                               bool singletonParenthesizedSubcircuit)
{
    const EisCdcAst node = expandCompositeShorthand(ast);
    if (node.kind == EisCdcAstKind::Parallel) {
        for (const EisCdcAst &child : node.children) {
            appendParallelMemberStack(child, out, tokenSeq,
                                    node.children.size() == 1
                                        && child.kind == EisCdcAstKind::Series);
        }
        return;
    }
    if (node.kind == EisCdcAstKind::Series) {
        if (singletonParenthesizedSubcircuit) {
            QString inner = astToBasicCdc(node);
            if (!inner.startsWith(QLatin1Char('[')))
                inner = QLatin1Char('[') + inner + QLatin1Char(']');
            CdcLayoutInput item;
            item.symbol = QStringLiteral("Ctr");
            item.element.kind = EisCdcAstKind::Element;
            item.element.element = QStringLiteral("Ctr");
            item.containerInnerCdc = inner;
            out.append(item);
            return;
        }
        appendAstToInputStack(node, out, tokenSeq);
        return;
    }
    out.append({node.element, false, EisCdcAstKind::Element, 0, node, {}});
}

void appendAstToInputStack(const EisCdcAst &ast, QVector<CdcLayoutInput> &out, int &tokenSeq)
{
    const EisCdcAst node = expandCompositeShorthand(ast);
    if (node.kind == EisCdcAstKind::Series) {
        const int tid = ++tokenSeq;
        out.append({QStringLiteral("["), true, EisCdcAstKind::Series, tid, {}});
        for (const EisCdcAst &child : node.children)
            appendAstToInputStack(child, out, tokenSeq);
        out.append({QStringLiteral("]"), true, EisCdcAstKind::Series, tid, {}});
        return;
    }
    if (node.kind == EisCdcAstKind::Parallel) {
        const int tid = ++tokenSeq;
        out.append({QStringLiteral("("), true, EisCdcAstKind::Parallel, tid, {}});
        for (const EisCdcAst &child : node.children) {
            appendParallelMemberStack(child, out, tokenSeq,
                                    node.children.size() == 1
                                        && child.kind == EisCdcAstKind::Series);
        }
        out.append({QStringLiteral(")"), true, EisCdcAstKind::Parallel, tid, {}});
        return;
    }
    out.append({node.element, false, EisCdcAstKind::Element, 0, node, {}});
}

QVector<CdcLayoutInput> buildCdcInputStack(const EisCdcAst &root)
{
    QVector<CdcLayoutInput> out;
    int tokenSeq = 0;
    appendAstToInputStack(root, out, tokenSeq);
    return out;
}

} // namespace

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

    processParallelElement = [&](const CdcLayoutInput &item, int x, int y) {
        const int nodeId = addLayoutNodeAt(item, x, y);
        const int fromId = nodeStack.at(nodeStack.size() - 2).nodeId;
        linkNodes(fromId, nodeId);
        nodeStack.last().listIds.append(nodeId);
        elementStack.pop_back();
        return QPair<int, int>{1, 1};
    };

    processParallelDummy = [&](int x, int y) {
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

        if (symbolStack.last() == QLatin1String("(")
            && (symbolStack.size() >= 2
                && (symbolStack.at(symbolStack.size() - 2) == QLatin1String(")")
                    || (symbolStack.size() >= 3
                        && symbolStack.at(symbolStack.size() - 2) == QLatin1String("]")
                        && symbolStack.at(symbolStack.size() - 3) == QLatin1String(")"))))) {
            const int dummyId = addDummyAt(x, y);
            const QVector<int> ends = nodeStack.takeLast().listIds;
            for (int otherId : ends)
                linkNodes(otherId, dummyId);
            nodeStack.append(NodeStackSlot::single(dummyId));
            return QPair<int, int>{1, 0};
        }

        return QPair<int, int>{0, 0};
    };

    processParallel = [&](int connToken, int x, int y) {
        int width = 0;
        int height = 0;
        const auto dummyWh = processParallelDummy(x, y);
        const int dummyWidth = dummyWh.first;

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

bool EisCircuitGraphCore::loadFromCdc(const QString &cdc, QString *errorOut)
{
    clear();
    initTerminals();

    QString err;
    const EisCdcAst ast = parseCdcAstTree(cdc, &err);
    if (!err.isEmpty() && ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = err;
        return false;
    }

    if (ast.children.isEmpty() && ast.element.isEmpty()) {
        linkNodes(kWeId, kCeReId);
        m_graphEdited = false;
        return true;
    }

    EisCdcAst root = expandCompositeShorthand(ast);
    if (root.kind == EisCdcAstKind::Element)
        root = EisCdcAst{EisCdcAstKind::Series, {}, {}, {root}};
    m_graphEdited = false;

    generateNodesFromCdcAst(root);
    return true;
}

void EisCircuitGraphCore::rearrangeFromBasicCdc(const QString &basicCdc)
{
    loadFromCdc(basicCdc.isEmpty() ? QStringLiteral("R") : basicCdc);
}

int EisCircuitGraphCore::addElement(const QString &symbol, qreal x, qreal y)
{
    const QString sym = symbol.trimmed();
    if (sym.isEmpty())
        return -1;
    markGraphEdited();
    EisElementRegistry::ElementDef def;
    if (EisElementRegistry::instance().lookup(sym, &def) && def.isContainer) {
        if (def.category == QLatin1String("user")) {
            const int id = addNodeInternal(NodeKind::Container, sym, sym, x, y);
            if (Node *n = findNode(id))
                n->innerCdc = def.innerCdc;
            autoWireSingleSeriesElement(id);
            return id;
        }
        return addContainer(def.innerCdc, x, y);
    }
    const int id = addNodeInternal(NodeKind::Element, sym, sym, x, y);
    autoWireSingleSeriesElement(id);
    return id;
}

int EisCircuitGraphCore::addContainer(const QString &innerCdc, qreal x, qreal y)
{
    markGraphEdited();
    const int id =
        addNodeInternal(NodeKind::Container, QStringLiteral("Ctr"), QStringLiteral("Ctr"), x, y);
    if (Node *n = findNode(id))
        n->innerCdc = innerCdc.trimmed().isEmpty() ? QStringLiteral("R") : innerCdc.trimmed();
    autoWireSingleSeriesElement(id);
    return id;
}

void EisCircuitGraphCore::setContainerInnerCdc(int nodeId, const QString &innerCdc)
{
    if (Node *n = findNode(nodeId)) {
        if (n->kind != NodeKind::Container)
            return;
        n->innerCdc = innerCdc.trimmed();
        markGraphEdited();
    }
}

int EisCircuitGraphCore::addDummy(qreal x, qreal y)
{
    markGraphEdited();
    return addNodeInternal(NodeKind::Dummy, QString(), QString(), x, y);
}

bool EisCircuitGraphCore::removeNode(int nodeId)
{
    if (nodeId == kWeId || nodeId == kCeReId)
        return false;
    Node *node = findNode(nodeId);
    if (!node)
        return false;

    const QList<int> outIds = node->outputs.keys();
    for (int toId : outIds)
        unlinkNodes(nodeId, toId);
    const QList<int> inIds = node->inputs.keys();
    for (int fromId : inIds)
        unlinkNodes(fromId, nodeId);

    m_nodes.erase(std::remove_if(m_nodes.begin(), m_nodes.end(),
                                 [nodeId](const Node &n) { return n.id == nodeId; }),
                  m_nodes.end());
    markGraphEdited();
    return true;
}

bool EisCircuitGraphCore::connectNodes(int fromId, int toId)
{
    if (fromId == kCeReId || toId == kWeId || fromId == toId)
        return false;
    const Node *from = findNode(fromId);
    const Node *to = findNode(toId);
    if (!from || !to)
        return false;
    if (from->kind == NodeKind::CeRe || to->kind == NodeKind::We)
        return false;
    // Default empty graph is WE→CE+RE; drop that shortcut when inserting elements in series.
    if ((fromId == kWeId && toId != kCeReId) || (toId == kCeReId && fromId != kWeId))
        unlinkNodes(kWeId, kCeReId);
    linkNodes(fromId, toId);
    markGraphEdited();
    return true;
}

bool EisCircuitGraphCore::disconnectNodes(int fromId, int toId)
{
    if (!findNode(fromId) || !findNode(toId))
        return false;
    unlinkNodes(fromId, toId);
    markGraphEdited();
    return true;
}

void EisCircuitGraphCore::moveNode(int nodeId, qreal x, qreal y)
{
    if (Node *n = findNode(nodeId))
        n->pos = QPointF(x, y);
}

void EisCircuitGraphCore::walkNodes(int nodeId, QStringList &stack, QSet<int> &visited,
                                    QSet<int> &pending, QString &statusMessage,
                                    bool &circuitValid)
{
    const Node *node = findNode(nodeId);
    if (!node)
        return;

    if (visited.contains(nodeId))
        return;

    const int numOut = node->outputs.size();

    if (nodeId == kWeId) {
        if (numOut <= 0) {
            statusMessage = QStringLiteral("WE is not connected to anything!");
            circuitValid = false;
            if (Node *we = findNode(kWeId))
                we->invalid = true;
            return;
        }
        if (node->outputs.contains(kCeReId)) {
            statusMessage = QStringLiteral("WE is shorted to CE+RE!");
            circuitValid = false;
            if (Node *we = findNode(kWeId))
                we->invalid = true;
            if (Node *ce = findNode(kCeReId))
                ce->invalid = true;
            return;
        }
        stack.append(QStringLiteral("["));
        if (numOut > 1) {
            stack.append(QStringLiteral("("));
            QSet<int> tmpPending = pending;
            for (int outId : orderedOutputIds(*node)) {
                stack.append(QStringLiteral("["));
                const int stackLen = stack.size();
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                if (!circuitValid)
                    return;
                closeBracketedParallelBranch(stack, stackLen);
            }
            for (int ident : QList<int>(pending.begin(), pending.end())) {
                if (tmpPending.contains(ident))
                    continue;
                pending.remove(ident);
                walkNodes(ident, stack, visited, pending, statusMessage, circuitValid);
            }
        } else {
            for (int outId : orderedOutputIds(*node))
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
        }
        return;
    }

    if (nodeId == kCeReId) {
        const int numIn = node->inputs.size();
        if (numIn > 1) {
            for (auto it = node->inputs.cbegin(); it != node->inputs.cend(); ++it) {
                if (!visited.contains(it.key())) {
                    pending.insert(nodeId);
                    return;
                }
            }
            if (pending.contains(nodeId))
                return;
            if (!stack.isEmpty() && stack.last() == QLatin1String("("))
                stack.removeLast();
            else if (stack.isEmpty() || stack.last() != QLatin1String(")"))
                stack.append(QStringLiteral(")"));
        }
        visited.insert(nodeId);
        stack.append(QStringLiteral("]"));
        return;
    }

    if (node->kind == NodeKind::Container) {
        const int numIn = node->inputs.size();
        if (numIn > 1) {
            for (auto it = node->inputs.cbegin(); it != node->inputs.cend(); ++it) {
                if (!visited.contains(it.key())) {
                    pending.insert(nodeId);
                    return;
                }
            }
            if (pending.contains(nodeId))
                return;
            if (stack.isEmpty() || stack.last() != QLatin1String(")"))
                stack.append(QStringLiteral(")"));
        }
        visited.insert(nodeId);
        if (numOut <= 0) {
            statusMessage = QStringLiteral("Container is missing a connection!");
            circuitValid = false;
            if (Node *mut = findNode(nodeId))
                mut->invalid = true;
            return;
        }
        QString userToken;
        if (userContainerToken(node, &userToken)) {
            stack.append(userToken);
            if (numOut > 1) {
                const QList<int> outIds = orderedOutputIds(*node);
                bool allPassthrough = true;
                for (int outId : outIds) {
                    if (!isPassthroughDummy(findNode(outId)))
                        allPassthrough = false;
                }
                if (!allPassthrough)
                    stack.append(QStringLiteral("("));
                QSet<int> tmpPending = pending;
                for (int outId : outIds) {
                    const Node *outNode = findNode(outId);
                    if (isPassthroughDummy(outNode)) {
                        walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                        if (!circuitValid)
                            return;
                        continue;
                    }
                    stack.append(QStringLiteral("["));
                    const int stackLen = stack.size();
                    walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                    if (!circuitValid)
                        return;
                    closeBracketedParallelBranch(stack, stackLen);
                }
                if (!allPassthrough)
                    stack.append(QStringLiteral(")"));
                for (int ident : QList<int>(pending.begin(), pending.end())) {
                    if (tmpPending.contains(ident))
                        continue;
                    pending.remove(ident);
                    walkNodes(ident, stack, visited, pending, statusMessage, circuitValid);
                }
            } else {
                for (int outId : orderedOutputIds(*node))
                    walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
            }
            return;
        }
        QString innerText = node->innerCdc.trimmed();
        if (innerText.isEmpty())
            innerText = QStringLiteral("R");
        QString parseInput = innerText;
        if (!parseInput.startsWith(QLatin1Char('[')))
            parseInput = QLatin1Char('[') + parseInput + QLatin1Char(']');
        QString err;
        const EisCdcAst innerAst = parseCdcAstTree(parseInput, &err);
        if (!err.isEmpty() || (innerAst.children.isEmpty() && innerAst.element.isEmpty())) {
            statusMessage = err.isEmpty() ? QStringLiteral("Invalid container sub-circuit") : err;
            circuitValid = false;
            if (Node *mut = findNode(nodeId))
                mut->invalid = true;
            return;
        }
        QString block = astToBasicCdc(innerAst);
        if (!block.startsWith(QLatin1Char('[')))
            block = QLatin1Char('[') + block + QLatin1Char(']');
        stack.append(QStringLiteral("("));
        stack.append(block);
        stack.append(QStringLiteral(")"));
        if (numOut > 1) {
            const QList<int> outIds = orderedOutputIds(*node);
            bool allPassthrough = true;
            for (int outId : outIds) {
                if (!isPassthroughDummy(findNode(outId)))
                    allPassthrough = false;
            }
            if (!allPassthrough)
                stack.append(QStringLiteral("("));
            QSet<int> tmpPending = pending;
            for (int outId : outIds) {
                const Node *outNode = findNode(outId);
                if (isPassthroughDummy(outNode)) {
                    walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                    if (!circuitValid)
                        return;
                    continue;
                }
                stack.append(QStringLiteral("["));
                const int stackLen = stack.size();
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                if (!circuitValid)
                    return;
                closeBracketedParallelBranch(stack, stackLen);
            }
            if (!allPassthrough)
                stack.append(QStringLiteral(")"));
            for (int ident : QList<int>(pending.begin(), pending.end())) {
                if (tmpPending.contains(ident))
                    continue;
                pending.remove(ident);
                walkNodes(ident, stack, visited, pending, statusMessage, circuitValid);
            }
        } else {
            for (int outId : orderedOutputIds(*node))
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
        }
        return;
    }

    if (node->kind == NodeKind::Element) {
        const int numIn = node->inputs.size();
        if (numIn > 1) {
            for (auto it = node->inputs.cbegin(); it != node->inputs.cend(); ++it) {
                if (!visited.contains(it.key())) {
                    pending.insert(nodeId);
                    return;
                }
            }
            if (pending.contains(nodeId))
                return;
            if (stack.isEmpty() || stack.last() != QLatin1String(")"))
                stack.append(QStringLiteral(")"));
        }
        visited.insert(nodeId);
        if (numOut <= 0) {
            statusMessage = QStringLiteral("%1 is missing a connection!").arg(node->label);
            circuitValid = false;
            if (Node *mut = findNode(nodeId))
                mut->invalid = true;
            return;
        }
        stack.append(node->symbol + node->extendedSuffix);
        if (numOut > 1) {
            const QList<int> outIds = orderedOutputIds(*node);
            bool allPassthrough = true;
            for (int outId : outIds) {
                if (!isPassthroughDummy(findNode(outId)))
                    allPassthrough = false;
            }
            if (!allPassthrough)
                stack.append(QStringLiteral("("));
            QSet<int> tmpPending = pending;
            for (int outId : outIds) {
                const Node *outNode = findNode(outId);
                if (isPassthroughDummy(outNode)) {
                    walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                    if (!circuitValid)
                        return;
                    continue;
                }
                stack.append(QStringLiteral("["));
                const int stackLen = stack.size();
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                if (!circuitValid)
                    return;
                closeBracketedParallelBranch(stack, stackLen);
            }
            if (!allPassthrough)
                stack.append(QStringLiteral(")"));
            for (int ident : QList<int>(pending.begin(), pending.end())) {
                if (tmpPending.contains(ident))
                    continue;
                pending.remove(ident);
                walkNodes(ident, stack, visited, pending, statusMessage, circuitValid);
            }
        } else {
            for (int outId : orderedOutputIds(*node))
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
        }
        return;
    }

    if (node->kind == NodeKind::Dummy) {
        const int numIn = node->inputs.size();
        const int numOut = node->outputs.size();
        if (numIn == 1 && numOut == 1) {
            visited.insert(nodeId);
            stack.append(QStringLiteral("("));
            for (int outId : orderedOutputIds(*node))
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
            if (!circuitValid)
                return;
            stack.append(QStringLiteral(")"));
            return;
        }
        if (!((numIn > 0 && numOut > 1) || (numIn > 1 && numOut > 0))) {
            statusMessage = QStringLiteral("A dummy node has insufficient connections!");
            circuitValid = false;
            if (Node *mut = findNode(nodeId))
                mut->invalid = true;
            return;
        }
        if (numIn > 1) {
            for (auto it = node->inputs.cbegin(); it != node->inputs.cend(); ++it) {
                if (!visited.contains(it.key())) {
                    pending.insert(nodeId);
                    return;
                }
            }
            if (pending.contains(nodeId))
                return;
            if (stack.isEmpty() || stack.last() != QLatin1String(")"))
                stack.append(QStringLiteral(")"));
        }
        visited.insert(nodeId);
        if (numOut > 1) {
            const QList<int> outIds = orderedOutputIds(*node);
            bool allPassthrough = true;
            for (int outId : outIds) {
                if (!isPassthroughDummy(findNode(outId)))
                    allPassthrough = false;
            }
            if (!allPassthrough)
                stack.append(QStringLiteral("("));
            QSet<int> tmpPending = pending;
            for (int outId : outIds) {
                const Node *outNode = findNode(outId);
                if (isPassthroughDummy(outNode)) {
                    walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                    if (!circuitValid)
                        return;
                    continue;
                }
                stack.append(QStringLiteral("["));
                const int stackLen = stack.size();
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
                if (!circuitValid)
                    return;
                closeBracketedParallelBranch(stack, stackLen);
            }
            if (!allPassthrough)
                stack.append(QStringLiteral(")"));
            for (int ident : QList<int>(pending.begin(), pending.end())) {
                if (tmpPending.contains(ident))
                    continue;
                pending.remove(ident);
                walkNodes(ident, stack, visited, pending, statusMessage, circuitValid);
            }
        } else {
            for (int outId : orderedOutputIds(*node))
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid);
        }
    }
}

EisCircuitGraphCore::RebuildResult EisCircuitGraphCore::rebuildCdc()
{
    RebuildResult result;
    result.statusMessage = QStringLiteral("OK");

    for (Node &n : m_nodes)
        n.invalid = false;

    QStringList stack;
    QSet<int> visited;
    QSet<int> pending;
    bool circuitValid = true;
    QString statusMessage = QStringLiteral("OK");

    walkNodes(kWeId, stack, visited, pending, statusMessage, circuitValid);

    for (Node &n : m_nodes) {
        if (n.kind == NodeKind::Element || n.kind == NodeKind::Container) {
            if (n.inputs.isEmpty() || n.outputs.isEmpty()) {
                n.invalid = true;
                result.statusMessage =
                    QStringLiteral("%1 has insufficient connections!").arg(n.label);
                return result;
            }
            if (!visited.contains(n.id)) {
                n.invalid = true;
                result.statusMessage = QStringLiteral("%1 was not visited!").arg(n.label);
                return result;
            }
        }
        if (n.kind == NodeKind::Dummy) {
            const int ni = n.inputs.size();
            const int no = n.outputs.size();
            if (ni == 1 && no == 1)
                continue;
            if (!((ni > 0 && no > 1) || (ni > 1 && no > 0))) {
                n.invalid = true;
                result.statusMessage =
                    QStringLiteral("Dummy %1 has insufficient connections (in=%2 out=%3)")
                        .arg(n.id)
                        .arg(ni)
                        .arg(no);
                return result;
            }
            if (!visited.contains(n.id)) {
                n.invalid = true;
                result.statusMessage = QStringLiteral("A dummy node was not visited!");
                return result;
            }
        }
    }

    if (!pending.isEmpty()) {
        result.statusMessage = QStringLiteral("The queue for nodes to visit is not empty!");
        return result;
    }

    QSet<int> required;
    for (const Node &n : m_nodes) {
        if (n.kind == NodeKind::Element || n.kind == NodeKind::Dummy
            || n.kind == NodeKind::Container)
            required.insert(n.id);
    }
    required.insert(kCeReId);
    if (required != visited) {
        for (int id : required) {
            if (visited.contains(id))
                continue;
            if (Node *mut = findNode(id))
                mut->invalid = true;
        }
        result.statusMessage = QStringLiteral("Disconnected node(s) detected!");
        return result;
    }

    const QString cdc = collapseParallelCompositeTokens(stack.join(QString()));
    if (cdc.isEmpty() || cdc == QLatin1String("[]") || cdc == QLatin1String("()")) {
        result.statusMessage = QStringLiteral("Circuit is empty");
        return result;
    }

    QString err;
    const EisCdcAst check = parseCdcAstTree(cdc, &err);
    if (!err.isEmpty() || (check.children.isEmpty() && check.element.isEmpty())) {
        result.statusMessage = err.isEmpty() ? QStringLiteral("Invalid CDC") : err;
        result.basicCdc = cdc;
        return result;
    }

    result.basicCdc = cdc;
    result.valid = circuitValid;
    if (!circuitValid)
        result.statusMessage = statusMessage;
    else
        result.statusMessage = QStringLiteral("OK");
    return result;
}

QVariantMap EisCircuitGraphCore::previewLayoutFromCdc(const QString &cdc, QString *errorOut)
{
    EisCircuitGraphCore core;
    if (!core.loadFromCdc(cdc, errorOut))
        return {};

    QVariantList nodeList;
    for (const Node &n : core.nodes()) {
        QVariantMap m;
        m.insert(QStringLiteral("id"), n.id);
        QString label = n.label;
        if (n.kind == NodeKind::Container) {
            EisElementRegistry::ElementDef def;
            QString userLabel;
            if (!n.symbol.isEmpty() && n.symbol != QLatin1String("Ctr"))
                userLabel = n.symbol;
            else if (!n.label.isEmpty() && n.label != QLatin1String("Ctr"))
                userLabel = n.label;
            if (!userLabel.isEmpty()
                && EisElementRegistry::instance().lookup(userLabel, &def)
                && def.category == QLatin1String("user")) {
                label = userLabel;
            } else {
                QString inner = n.innerCdc;
                if (inner.startsWith(QLatin1Char('[')) && inner.endsWith(QLatin1Char(']')))
                    inner = inner.mid(1, inner.size() - 2);
                label = inner.isEmpty() ? QStringLiteral("Ctr")
                                        : QStringLiteral("Ctr (%1)").arg(inner.left(24));
            }
        }
        m.insert(QStringLiteral("label"), label);
        m.insert(QStringLiteral("kind"),
                 n.kind == NodeKind::We ? QStringLiteral("we")
                 : n.kind == NodeKind::CeRe ? QStringLiteral("cere")
                 : n.kind == NodeKind::Container ? QStringLiteral("container")
                                                 : QStringLiteral("element"));
        m.insert(QStringLiteral("x"), n.pos.x());
        m.insert(QStringLiteral("y"), n.pos.y());
        nodeList.append(m);
    }

    QVariantList edgeList;
    QSet<QPair<int, int>> seen;
    for (const Node &n : core.nodes()) {
        for (auto it = n.outputs.cbegin(); it != n.outputs.cend(); ++it) {
            const QPair<int, int> key(n.id, it.key());
            if (seen.contains(key))
                continue;
            seen.insert(key);
            QVariantMap e;
            e.insert(QStringLiteral("from"), n.id);
            e.insert(QStringLiteral("to"), it.key());
            edgeList.append(e);
        }
    }

    QVariantMap out;
    out.insert(QStringLiteral("nodes"), nodeList);
    out.insert(QStringLiteral("edges"), edgeList);
    return out;
}

} // namespace Ms
