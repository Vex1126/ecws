#include "EisCircuitEditor.h"

#include "EisElementRegistry.h"

namespace Ms {

void EisCircuitEditor::clear()
{
    if (m_subEditActive) {
        m_subEditActive = false;
        m_subEditContainerId = 0;
        emit subcircuitEditChanged();
    }
    bumpGraphRevision();
    m_graph.clear();
    m_graph.initTerminals();
    m_selectedNodeId = 0;
    m_selectedNodeIds.clear();
    m_statusMessage.clear();
    m_circuitValid = false;
    m_basicCdc.clear();
    m_extendedCdc.clear();
    m_parameters.clear();
    m_parametersReady = false;
    m_useCppImpedance = true;
    m_simPreviewRows.clear();
    m_pyimpspecError.clear();
    emitGraph();
    emit parametersChanged();
    emit previewChanged();
}

QStringList EisCircuitEditor::elementPalette() const
{
    return EisElementRegistry::instance().paletteSymbols();
}

QString EisCircuitEditor::tlmHelpForSymbol(const QString &symbol) const
{
    return EisElementRegistry::instance().tlmVariantHelp(symbol);
}

QVariantList EisCircuitEditor::elementPaletteEntries() const
{
    return EisElementRegistry::instance().paletteEntries();
}

} // namespace Ms
