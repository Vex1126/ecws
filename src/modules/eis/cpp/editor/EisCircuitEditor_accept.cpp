#include "EisCircuitEditor.h"

#include "EisCircuitValidator.h"



namespace Ms {

bool EisCircuitEditor::tryAcceptCdc(QString *cdcOut)
{
    syncFromGraphRebuild();
    if (!m_circuitValid)
        return false;

    const QString acceptCdc =
        (m_parametersReady && !m_extendedCdc.isEmpty()) ? m_extendedCdc : m_basicCdc;
    QString valErr;
    if (!EisCircuitValidator::validate(acceptCdc, &valErr)) {
        m_statusMessage = valErr;
        m_circuitValid = false;
        emit graphChanged();
        return false;
    }
    if (cdcOut)
        *cdcOut = acceptCdc;
    return true;
}

void EisCircuitEditor::bumpGraphRevision()
{
    ++m_graphRevision;
    emit graphRevisionChanged();
}

void EisCircuitEditor::emitGraph()
{
    emit graphChanged();
}

} // namespace Ms
