#include "EisCircuitEditor.h"

#include "EisElementRegistry.h"

#include <algorithm>



namespace Ms {

void EisCircuitEditor::loadFromCdc(const QString &cdc)
{
    if (m_subEditActive) {
        m_subEditActive = false;
        m_subEditContainerId = 0;
        emit subcircuitEditChanged();
    }
    bumpGraphRevision();
    clearNodeSelection();

    QString err;
    if (!m_graph.loadFromCdc(cdc, &err)) {
        syncFromGraphRebuild();
        m_statusMessage = err.isEmpty() ? QStringLiteral("Unable to parse circuit CDC") : err;
        m_circuitValid = false;
        m_extendedCdc = m_basicCdc;
        m_parameters.clear();
        m_parametersReady = false;
        m_simPreviewRows.clear();
        m_pyimpspecError.clear();
        emitGraph();
        emit parametersChanged();
        emit previewChanged();
        return;
    }
    finishGraphEdit();
}

void EisCircuitEditor::parseCdcInput(const QString &cdc)
{
    loadFromCdc(cdc);
}

void EisCircuitEditor::rearrangeNodes()
{
    m_graph.rearrangeFromBasicCdc(m_basicCdc);
    finishGraphEdit();
}

void EisCircuitEditor::setNodeLabel(int nodeId, const QString &label)
{
    m_graph.setNodeLabel(nodeId, label);
    finishGraphEdit();
}

int EisCircuitEditor::addElement(const QString &symbol, qreal x, qreal y)
{
    const int id = m_graph.addElement(symbol, x, y);
    if (id < 0)
        return -1;
    finishGraphEdit();
    return id;
}

int EisCircuitEditor::addDummy(qreal x, qreal y)
{
    const int id = m_graph.addDummy(x, y);
    finishGraphEdit();
    return id;
}

int EisCircuitEditor::addContainer(const QString &innerCdc, qreal x, qreal y)
{
    const int id = m_graph.addContainer(innerCdc, x, y);
    if (id < 0)
        return -1;
    finishGraphEdit();
    return id;
}

void EisCircuitEditor::setContainerInnerCdc(int nodeId, const QString &innerCdc)
{
    m_graph.setContainerInnerCdc(nodeId, innerCdc);
    finishGraphEdit();
}

void EisCircuitEditor::syncUserElementsStatus()
{
    const auto st = EisElementRegistry::instance().userDefinedStatus();
    m_userElementsCount = st.count;
    m_userElementsHint = st.message;
}

void EisCircuitEditor::reloadUserDefinedElements()
{
    EisElementRegistry::instance().reloadUserDefined();
    syncUserElementsStatus();
    emit userElementsChanged();
    emit graphChanged();
}

} // namespace Ms
