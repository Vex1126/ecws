#include "EisCircuitEditor.h"

#include <algorithm>

#include <QSet>

namespace Ms {

QVariantList EisCircuitEditor::nodes() const
{
    QVariantList out;
    for (const EisCircuitGraphCore::Node &n : m_graph.nodes()) {
        QVariantMap m;
        m.insert(QStringLiteral("id"), n.id);
        m.insert(QStringLiteral("label"), n.label);
        m.insert(QStringLiteral("userLabel"), n.userLabel);
        m.insert(QStringLiteral("symbol"), n.symbol);
        m.insert(QStringLiteral("x"), n.pos.x());
        m.insert(QStringLiteral("y"), n.pos.y());
        m.insert(QStringLiteral("kind"),
                 n.kind == EisCircuitGraphCore::NodeKind::We ? QStringLiteral("we")
                 : n.kind == EisCircuitGraphCore::NodeKind::CeRe ? QStringLiteral("cere")
                 : n.kind == EisCircuitGraphCore::NodeKind::Dummy ? QStringLiteral("dummy")
                 : n.kind == EisCircuitGraphCore::NodeKind::Container ? QStringLiteral("container")
                                                                        : QStringLiteral("element"));
        m.insert(QStringLiteral("innerCdc"), n.innerCdc);
        m.insert(QStringLiteral("invalid"), n.invalid);
        m.insert(QStringLiteral("selected"), m_selectedNodeIds.contains(n.id));
        m.insert(QStringLiteral("hasInput"), n.kind != EisCircuitGraphCore::NodeKind::We);
        m.insert(QStringLiteral("hasOutput"), n.kind != EisCircuitGraphCore::NodeKind::CeRe);
        out.append(m);
    }
    return out;
}

QVariantList EisCircuitEditor::links() const
{
    QVariantList out;
    QSet<QPair<int, int>> seen;
    for (const EisCircuitGraphCore::Node &n : m_graph.nodes()) {
        for (auto it = n.outputs.cbegin(); it != n.outputs.cend(); ++it) {
            const QPair<int, int> key(n.id, it.key());
            if (seen.contains(key))
                continue;
            seen.insert(key);
            QVariantMap m;
            m.insert(QStringLiteral("from"), n.id);
            m.insert(QStringLiteral("to"), it.key());
            out.append(m);
        }
    }
    return out;
}

QVariantList EisCircuitEditor::selectedNodeIds() const
{
    QVariantList out;
    QList<int> ids = m_selectedNodeIds.values();
    std::sort(ids.begin(), ids.end());
    for (int id : ids)
        out.append(id);
    return out;
}

bool EisCircuitEditor::nodeExists(int nodeId) const
{
    for (const EisCircuitGraphCore::Node &n : m_graph.nodes()) {
        if (n.id == nodeId)
            return true;
    }
    return false;
}

void EisCircuitEditor::selectNode(int nodeId, bool additive)
{
    if (!nodeExists(nodeId))
        return;
    if (!additive) {
        if (m_selectedNodeIds.size() == 1 && m_selectedNodeIds.contains(nodeId)
            && m_selectedNodeId == nodeId)
            return;
        m_selectedNodeIds.clear();
        m_selectedNodeIds.insert(nodeId);
        m_selectedNodeId = nodeId;
        emit selectedNodeIdChanged();
        emit selectedNodeIdsChanged();
        return;
    }
    if (m_selectedNodeIds.contains(nodeId))
        m_selectedNodeIds.remove(nodeId);
    else
        m_selectedNodeIds.insert(nodeId);
    m_selectedNodeId = nodeId;
    emit selectedNodeIdChanged();
    emit selectedNodeIdsChanged();
}

void EisCircuitEditor::clearNodeSelection()
{
    if (m_selectedNodeIds.isEmpty() && m_selectedNodeId == 0)
        return;
    m_selectedNodeIds.clear();
    m_selectedNodeId = 0;
    emit selectedNodeIdChanged();
    emit selectedNodeIdsChanged();
}

void EisCircuitEditor::setSelectedNodeId(int id)
{
    if (id == 0)
        clearNodeSelection();
    else
        selectNode(id, false);
}

int EisCircuitEditor::removeSelectedNodes()
{
    QList<int> ids = m_selectedNodeIds.values();
    if (ids.isEmpty() && m_selectedNodeId != 0 && nodeExists(m_selectedNodeId))
        ids.append(m_selectedNodeId);
    if (ids.isEmpty())
        return 0;
    int removed = 0;
    for (int id : ids) {
        if (removeNode(id))
            ++removed;
    }
    m_selectedNodeIds.clear();
    m_selectedNodeId = 0;
    emit selectedNodeIdChanged();
    emit selectedNodeIdsChanged();
    return removed;
}

} // namespace Ms
