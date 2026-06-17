#include "EisCircuitEditor.h"

#include "EisElementRegistry.h"
#include "EisImpedancePolicy.h"
#include "EisPyimpspecBridge.h"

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
    QVariantList out;
    if (!pyimpspecAvailable()) {
        return EisElementRegistry::instance().paletteEntries();
    }
    QVariantMap req;
    req.insert(QStringLiteral("cmd"), QStringLiteral("list_elements"));
    const QVariantMap res = EisPyimpspecBridge::instance().invoke(req);
    if (!res.value(QStringLiteral("ok")).toBool()) {
        for (const QString &sym : elementPalette()) {
            QVariantMap m;
            m.insert(QStringLiteral("symbol"), sym);
            m.insert(QStringLiteral("description"), sym);
            out.append(m);
        }
        return out;
    }
    const QVariantList elements = res.value(QStringLiteral("elements")).toList();
    for (const QVariant &v : elements) {
        const QVariantMap m = v.toMap();
        if (!m.value(QStringLiteral("symbol")).toString().isEmpty())
            out.append(m);
    }
    return out;
}

} // namespace Ms
