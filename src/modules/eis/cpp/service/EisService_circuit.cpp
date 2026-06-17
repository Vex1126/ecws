#include "EisService.h"
#include "EisServiceInternal.h"

#include "EisCircuitGraphCore.h"

#include <QtConcurrent/QtConcurrentRun>
#include <QTimer>

using namespace Ms::EisServiceDetail;


namespace Ms {

bool EisService::cppCircuitEditorEnabled() const
{
    return qEnvironmentVariableIntValue("EC_EIS_DISABLE_CPP_CIRCUIT_EDITOR") == 0;
}

void EisService::prepareCircuitEditorSession(const CircuitEditorSessionInput &input)
{
    m_circuitEditor.reloadUserDefinedElements();
    m_circuitEditor.setPreviewDataRows(input.previewDataRows);
    m_circuitEditor.setNumPerDecade(input.numPerDecade > 0 ? input.numPerDecade : 10);
    m_circuitEditor.loadFromCdc(input.initialCdc);
}

void EisService::prepareCircuitEditor(const QString &initialCdc,
                                      const QVariantList &previewDataRows,
                                      int numPerDecade)
{
    CircuitEditorSessionInput input;
    input.initialCdc = initialCdc;
    input.previewDataRows = previewDataRows;
    input.numPerDecade = numPerDecade;
    prepareCircuitEditorSession(input);
}

bool EisService::parseCircuitEditorCdc(const QString &cdc)
{
    m_circuitEditor.parseCdcInput(cdc.trimmed());
    return m_circuitEditor.circuitValid();
}

QVariantMap EisService::circuitPreviewFromCdc(const QString &cdc) const
{
    QString err;
    return EisCircuitGraphCore::previewLayoutFromCdc(cdc, &err);
}

void EisService::scheduleCircuitPreviewLayout(const QString &cdc)
{
    const QString trimmed = cdc.trimmed();
    QMetaObject::invokeMethod(
        this, [this, trimmed]() { requestCircuitPreviewLayout(trimmed); }, Qt::QueuedConnection);
}

void EisService::requestCircuitPreviewLayout(const QString &cdc)
{
    const QString trimmed = cdc.trimmed();
    m_circuitPreviewRequestCdc = trimmed;
    if (trimmed.isEmpty()) {
        m_circuitPreviewWatcher.cancel();
        m_circuitPreviewCdc.clear();
        m_circuitPreviewLayout.clear();
        emit circuitPreviewLayoutChanged();
        return;
    }
    if (trimmed == m_circuitPreviewCdc) {
        const QVariantList nodes = m_circuitPreviewLayout.value(QStringLiteral("nodes")).toList();
        if (!nodes.isEmpty()) {
            emit circuitPreviewLayoutChanged();
            return;
        }
    }
    if (autotestMode() && !autotestUseRealCircuitParser() && !integrationTestMode()) {
        m_circuitPreviewCdc = trimmed;
        m_circuitPreviewLayout = autotestStubCircuitLayout();
        QTimer::singleShot(0, this, [this, trimmed]() {
            qInfo().noquote() << "[eis.service] circuitPreviewLayout ready (autotest stub) cdc="
                              << trimmed << "nodes="
                              << m_circuitPreviewLayout.value(QStringLiteral("nodes")).toList().size();
            emit circuitPreviewLayoutChanged();
        });
        return;
    }
    m_circuitPreviewWatcher.cancel();
    const QFuture<QVariantMap> future = QtConcurrent::run(circuitLayoutFromCdc, trimmed);
    m_circuitPreviewWatcher.setFuture(future);
}

void EisService::onCircuitPreviewLayoutFinished()
{
    if (m_circuitPreviewWatcher.isCanceled())
        return;
    const QString requested = m_circuitPreviewRequestCdc.trimmed();
    if (requested.isEmpty())
        return;
    m_circuitPreviewCdc = requested;
    m_circuitPreviewLayout = m_circuitPreviewWatcher.result();
    qInfo().noquote() << "[eis.service] circuitPreviewLayout ready cdc=" << requested
                      << "nodes="
                      << m_circuitPreviewLayout.value(QStringLiteral("nodes")).toList().size();
    emit circuitPreviewLayoutChanged();
}

} // namespace Ms
