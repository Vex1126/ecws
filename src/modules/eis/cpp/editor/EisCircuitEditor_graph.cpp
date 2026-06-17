#include "EisCircuitEditor.h"



namespace Ms {

bool EisCircuitEditor::removeNode(int nodeId)
{
    if (!m_graph.removeNode(nodeId))
        return false;
    if (m_selectedNodeIds.remove(nodeId)) {
        if (m_selectedNodeId == nodeId) {
            m_selectedNodeId = m_selectedNodeIds.isEmpty() ? 0 : *m_selectedNodeIds.constBegin();
            emit selectedNodeIdChanged();
        }
        emit selectedNodeIdsChanged();
    }
    finishGraphEdit();
    return true;
}

bool EisCircuitEditor::connectNodes(int fromId, int toId)
{
    if (!m_graph.connectNodes(fromId, toId))
        return false;
    finishGraphEdit();
    return true;
}

bool EisCircuitEditor::disconnectNodes(int fromId, int toId)
{
    if (!m_graph.disconnectNodes(fromId, toId))
        return false;
    finishGraphEdit();
    return true;
}

void EisCircuitEditor::moveNode(int nodeId, qreal x, qreal y)
{
    m_graph.moveNode(nodeId, x, y);
    emit graphChanged();
}

} // namespace Ms
