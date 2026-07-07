#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

#include "EisElementRegistry.h"

#include <algorithm>


namespace Ms {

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
        QString trimmed = label.trimmed();
        bool numeric = false;
        trimmed.toInt(&numeric);
        if (numeric && !trimmed.isEmpty()) {
            n->userLabel.clear();
        } else {
            const QString sym = n->symbol;
            if (!sym.isEmpty() && trimmed.startsWith(sym + QLatin1Char('_')))
                trimmed = trimmed.mid(sym.size() + 1);
            n->userLabel = trimmed;
        }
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

} // namespace Ms
