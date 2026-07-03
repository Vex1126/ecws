#include "EisCircuitEditor.h"

#include "EisElementRegistry.h"

namespace Ms {

EisCircuitEditor::EisCircuitEditor(QObject *parent)
    : QObject(parent)
{
    syncUserElementsStatus();
    m_previewDebounce.setInterval(220);
    m_previewDebounce.setSingleShot(true);
    connect(&m_previewDebounce, &QTimer::timeout, this, &EisCircuitEditor::scheduleSimulationPreview);
    connect(&m_simWatcher, &QFutureWatcher<QVariantMap>::finished, this, [this]() {
        m_previewBusy = false;
        emit previewChanged();
        if (m_simWatcher.isCanceled())
            return;
        applySimulationResult(m_simWatcher.result());
    });
}

EisCircuitEditor::~EisCircuitEditor()
{
    m_simWatcher.cancel();
    m_simWatcher.waitForFinished();
}

bool EisCircuitEditor::pyimpspecAvailable() const
{
    // This getter is reached synchronously while QML constructs the fitting
    // and simulation pages.  Probing Python here can block the GUI for tens of
    // seconds on a cold external-runtime import, causing the daemon heartbeat to kill
    // primary-host.  The editor has a complete built-in registry/impedance
    // path, so page construction never probes an external runtime.
    return false;
}

void EisCircuitEditor::syncFromGraphRebuild()
{
    const EisCircuitGraphCore::RebuildResult rebuilt = m_graph.rebuildCdc();
    m_statusMessage = rebuilt.statusMessage;
    m_circuitValid = rebuilt.valid;
    m_basicCdc = rebuilt.basicCdc;
    if (!m_circuitValid)
        m_extendedCdc = rebuilt.basicCdc;
    else if (!m_parametersReady)
        m_extendedCdc = rebuilt.basicCdc;
}

void EisCircuitEditor::finishGraphEdit()
{
    syncFromGraphRebuild();
    if (m_circuitValid)
        refreshParameters();
    else {
        m_parameters.clear();
        m_parametersReady = false;
        m_simPreviewRows.clear();
        emit parametersChanged();
        emit previewChanged();
    }
    emitGraph();
}

} // namespace Ms
