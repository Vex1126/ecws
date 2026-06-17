#include "EisCircuitEditor.h"

#include <algorithm>



namespace Ms {

bool EisCircuitEditor::beginSubcircuitEdit(int containerNodeId)
{
    if (m_subEditActive)
        return false;

    const QVector<EisCircuitGraphCore::Node> &nodes = m_graph.nodes();
    auto it = std::find_if(nodes.cbegin(), nodes.cend(),
                           [containerNodeId](const EisCircuitGraphCore::Node &n) {
                               return n.id == containerNodeId
                                      && n.kind == EisCircuitGraphCore::NodeKind::Container;
                           });
    if (it == nodes.cend())
        return false;

    m_mainGraphSnapshot = m_graph;
    m_mainSelectedNodeId = m_selectedNodeId;
    m_subEditContainerId = containerNodeId;
    m_subEditActive = true;

    QString inner = it->innerCdc.trimmed();
    if (inner.isEmpty())
        inner = QStringLiteral("[R]");
    if (!inner.startsWith(QLatin1Char('[')))
        inner = QLatin1Char('[') + inner + QLatin1Char(']');

    m_graph.clear();
    m_graph.initTerminals();
    QString err;
    if (!m_graph.loadFromCdc(inner, &err) && !err.isEmpty()) {
        m_statusMessage = err;
        m_circuitValid = false;
    } else {
        syncFromGraphRebuild();
    }
    m_selectedNodeId = 0;
    emit subcircuitEditChanged();
    emitGraph();
    return true;
}

bool EisCircuitEditor::applySubcircuitEdit()
{
    if (!m_subEditActive)
        return false;

    QString innerCdc;
    if (!tryAcceptCdc(&innerCdc))
        return false;

    m_graph = m_mainGraphSnapshot;
    m_subEditActive = false;
    m_graph.setContainerInnerCdc(m_subEditContainerId, innerCdc);
    m_selectedNodeId = m_subEditContainerId;
    m_subEditContainerId = 0;
    finishGraphEdit();
    emit subcircuitEditChanged();
    return true;
}

void EisCircuitEditor::cancelSubcircuitEdit()
{
    if (!m_subEditActive)
        return;

    m_graph = m_mainGraphSnapshot;
    m_subEditActive = false;
    m_subEditContainerId = 0;
    m_selectedNodeId = m_mainSelectedNodeId;
    syncFromGraphRebuild();
    emit subcircuitEditChanged();
    emitGraph();
    if (m_circuitValid)
        refreshParameters();
}

} // namespace Ms
