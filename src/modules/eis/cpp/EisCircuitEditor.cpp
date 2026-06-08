#include "EisCircuitEditor.h"

#include "EisCircuitValidator.h"
#include "EisElementRegistry.h"
#include "EisImpedanceCore.h"
#include "EisImpedancePolicy.h"
#include "EisPyimpspecBridge.h"

#include <algorithm>

#include <QtConcurrent/QtConcurrentRun>
#include <QPair>
#include <QSet>
#include <QVariantMap>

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
    return !preferCppImpedancePath() && EisPyimpspecBridge::instance().isAvailable();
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

QVariantList EisCircuitEditor::nodes() const
{
    QVariantList out;
    for (const EisCircuitGraphCore::Node &n : m_graph.nodes()) {
        QVariantMap m;
        m.insert(QStringLiteral("id"), n.id);
        m.insert(QStringLiteral("label"), n.label);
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

void EisCircuitEditor::setPreviewDataRows(const QVariantList &rows)
{
    m_dataPreviewRows = rows;
    extractPreviewFrequencies();
    emit previewChanged();
    if (m_parametersReady)
        m_previewDebounce.start();
}

void EisCircuitEditor::setNumPerDecade(int n)
{
    m_numPerDecade = qMax(1, n);
}

void EisCircuitEditor::extractPreviewFrequencies()
{
    m_previewFrequencies.clear();
    for (const QVariant &v : m_dataPreviewRows) {
        const QVariantMap row = v.toMap();
        const double f = row.value(QStringLiteral("freq")).toDouble();
        if (f > 0)
            m_previewFrequencies.append(f);
    }
}

void EisCircuitEditor::setUseAdmittanceUnits(bool on)
{
    if (m_useAdmittanceUnits == on)
        return;
    m_useAdmittanceUnits = on;
    emit previewChanged();
}

void EisCircuitEditor::refreshParameters()
{
    m_parameters.clear();
    m_parametersReady = false;
    m_pyimpspecError.clear();
    if (!m_circuitValid || m_basicCdc.isEmpty()) {
        emit parametersChanged();
        return;
    }

    const EisImpedanceCore::CircuitParametersResult built =
        EisImpedanceCore::circuitParameters(m_basicCdc);
    if (built.ok) {
        m_useCppImpedance = true;
        m_parameters = built.parameters;
        m_extendedCdc = built.extendedCdc;
        m_parametersReady = !m_parameters.isEmpty();
        m_pyimpspecError.clear();
        emit parametersChanged();
        m_previewDebounce.start();
        return;
    }

    m_useCppImpedance = true;
    m_pyimpspecError = built.error;
    if (m_pyimpspecError.isEmpty())
        m_pyimpspecError = QStringLiteral("C++ impedance model failed for this CDC");
    emit parametersChanged();
}

QVariantList EisCircuitEditor::parametersForBridge() const
{
    return m_parameters;
}

void EisCircuitEditor::applySimulationResult(const QVariantMap &result)
{
    if (!result.value(QStringLiteral("ok")).toBool()) {
        m_pyimpspecError = result.value(QStringLiteral("error")).toString();
        emit parametersChanged();
        return;
    }
    const QVariantList lineRows = result.value(QStringLiteral("line_rows")).toList();
    m_simPreviewRows = lineRows.isEmpty() ? result.value(QStringLiteral("marker_rows")).toList()
                                          : lineRows;
    const QString ext = result.value(QStringLiteral("extended_cdc")).toString();
    if (!ext.isEmpty())
        m_extendedCdc = ext;
    emit previewChanged();
}

void EisCircuitEditor::scheduleSimulationPreview()
{
    if (!m_circuitValid || !m_parametersReady)
        return;
    if (m_simWatcher.isRunning())
        m_simWatcher.cancel();

    const QVariantList params = parametersForBridge();
    const QVector<double> freqs = m_previewFrequencies;
    const int numPerDecade = m_numPerDecade;
    const QString extendedCdc = m_extendedCdc;
    const QString basicCdc = m_basicCdc;
    const bool useCpp = m_useCppImpedance || preferCppImpedancePath() || !pyimpspecAvailable();

    if (useCpp) {
        m_previewBusy = true;
        emit previewChanged();
        const EisImpedanceCore::SimulateResult sim =
            EisImpedanceCore::simulate(basicCdc, params, freqs, numPerDecade);
        QVariantMap out;
        out.insert(QStringLiteral("ok"), sim.ok);
        out.insert(QStringLiteral("error"), sim.error);
        out.insert(QStringLiteral("line_rows"), sim.lineRows);
        out.insert(QStringLiteral("marker_rows"), sim.markerRows);
        out.insert(QStringLiteral("extended_cdc"), sim.extendedCdc);
        m_previewBusy = false;
        applySimulationResult(out);
        emit previewChanged();
        return;
    }

    m_previewBusy = true;
    emit previewChanged();

    QFuture<QVariantMap> future = QtConcurrent::run(
        [params, freqs, numPerDecade, extendedCdc, basicCdc]() {
            QVariantMap req;
            req.insert(QStringLiteral("cmd"), QStringLiteral("simulate"));
            req.insert(QStringLiteral("extended_cdc"), extendedCdc);
            req.insert(QStringLiteral("cdc"), basicCdc);
            req.insert(QStringLiteral("parameters"), params);
            req.insert(QStringLiteral("num_per_decade"), numPerDecade);
            QVariantList freqList;
            for (double f : freqs)
                freqList.append(f);
            req.insert(QStringLiteral("frequencies"), freqList);
            return EisPyimpspecBridge::instance().invoke(req, 60000);
        });
    m_simWatcher.setFuture(future);
}

void EisCircuitEditor::setParameterValue(int index, double value)
{
    if (index < 0 || index >= m_parameters.size())
        return;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("value"), value);
    m_parameters[index] = row;
    emit parametersChanged();
    m_previewDebounce.start();
}

void EisCircuitEditor::setParameterFixed(int index, bool fixed)
{
    if (index < 0 || index >= m_parameters.size())
        return;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("fixed"), fixed);
    m_parameters[index] = row;
    emit parametersChanged();
    m_previewDebounce.start();
}

void EisCircuitEditor::setParameterLowerLimit(int index, double limit, bool enabled)
{
    if (index < 0 || index >= m_parameters.size())
        return;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("lower_limit"), limit);
    row.insert(QStringLiteral("lower_enabled"), enabled);
    m_parameters[index] = row;
    emit parametersChanged();
    m_previewDebounce.start();
}

void EisCircuitEditor::setParameterUpperLimit(int index, double limit, bool enabled)
{
    if (index < 0 || index >= m_parameters.size())
        return;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("upper_limit"), limit);
    row.insert(QStringLiteral("upper_enabled"), enabled);
    m_parameters[index] = row;
    emit parametersChanged();
    m_previewDebounce.start();
}

void EisCircuitEditor::resetParameter(int index)
{
    if (index < 0 || index >= m_parameters.size())
        return;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("value"), row.value(QStringLiteral("default_value")));
    row.insert(QStringLiteral("fixed"), false);
    row.insert(QStringLiteral("lower_enabled"), false);
    row.insert(QStringLiteral("upper_enabled"), false);
    m_parameters[index] = row;
    emit parametersChanged();
    m_previewDebounce.start();
}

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
