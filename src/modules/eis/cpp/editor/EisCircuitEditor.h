#pragma once

#include <QObject>
#include <QSet>
#include <QTimer>
#include <QFutureWatcher>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

#include "EisCircuitGraphCore.h"

namespace Ms {

class EisCircuitEditor : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("Use EisService.circuitEditor")

    Q_PROPERTY(QVariantList nodes READ nodes NOTIFY graphChanged)
    Q_PROPERTY(QVariantList links READ links NOTIFY graphChanged)
    Q_PROPERTY(QString statusMessage READ statusMessage NOTIFY graphChanged)
    Q_PROPERTY(bool circuitValid READ circuitValid NOTIFY graphChanged)
    Q_PROPERTY(QString basicCdc READ basicCdc NOTIFY graphChanged)
    Q_PROPERTY(int graphRevision READ graphRevision NOTIFY graphRevisionChanged)
    Q_PROPERTY(QString extendedCdc READ extendedCdc NOTIFY parametersChanged)
    Q_PROPERTY(int selectedNodeId READ selectedNodeId WRITE setSelectedNodeId NOTIFY selectedNodeIdChanged)
    Q_PROPERTY(QVariantList selectedNodeIds READ selectedNodeIds NOTIFY selectedNodeIdsChanged)
    Q_PROPERTY(QVariantList parameters READ parameters NOTIFY parametersChanged)
    Q_PROPERTY(bool parametersReady READ parametersReady NOTIFY parametersChanged)
    Q_PROPERTY(QVariantList dataPreviewRows READ dataPreviewRows NOTIFY previewChanged)
    Q_PROPERTY(QVariantList simPreviewRows READ simPreviewRows NOTIFY previewChanged)
    Q_PROPERTY(bool pyimpspecAvailable READ pyimpspecAvailable CONSTANT)
    Q_PROPERTY(QString pyimpspecError READ pyimpspecError NOTIFY parametersChanged)
    Q_PROPERTY(bool previewBusy READ previewBusy NOTIFY previewChanged)
    Q_PROPERTY(bool useAdmittanceUnits READ useAdmittanceUnits WRITE setUseAdmittanceUnits NOTIFY
                   previewChanged)
    Q_PROPERTY(bool usingCppImpedance READ usingCppImpedance NOTIFY parametersChanged)
    Q_PROPERTY(bool subcircuitEditActive READ subcircuitEditActive NOTIFY subcircuitEditChanged)
    Q_PROPERTY(int subcircuitContainerId READ subcircuitContainerId NOTIFY subcircuitEditChanged)
    Q_PROPERTY(QString userElementsHint READ userElementsHint NOTIFY userElementsChanged)
    Q_PROPERTY(int userElementsCount READ userElementsCount NOTIFY userElementsChanged)

public:
    explicit EisCircuitEditor(QObject *parent = nullptr);
    ~EisCircuitEditor() override;

    QVariantList nodes() const;
    QVariantList links() const;
    QString statusMessage() const { return m_statusMessage; }
    bool circuitValid() const { return m_circuitValid; }
    QString basicCdc() const { return m_basicCdc; }
    int graphRevision() const { return m_graphRevision; }
    QString extendedCdc() const { return m_extendedCdc; }
    int selectedNodeId() const { return m_selectedNodeId; }
    void setSelectedNodeId(int id);
    QVariantList selectedNodeIds() const;
    Q_INVOKABLE void selectNode(int nodeId, bool additive);
    Q_INVOKABLE void clearNodeSelection();
    Q_INVOKABLE int removeSelectedNodes();
    QVariantList parameters() const { return m_parameters; }
    bool parametersReady() const { return m_parametersReady; }
    QVariantList dataPreviewRows() const { return m_dataPreviewRows; }
    QVariantList simPreviewRows() const { return m_simPreviewRows; }
    bool pyimpspecAvailable() const;
    QString pyimpspecError() const { return m_pyimpspecError; }
    bool previewBusy() const { return m_previewBusy; }
    bool useAdmittanceUnits() const { return m_useAdmittanceUnits; }
    void setUseAdmittanceUnits(bool on);
    /** True when the active circuit uses built-in C++ Z(ω) with parameters ready. */
    bool usingCppImpedance() const { return m_useCppImpedance && m_parametersReady; }
    bool subcircuitEditActive() const { return m_subEditActive; }
    int subcircuitContainerId() const { return m_subEditContainerId; }
    QString userElementsHint() const { return m_userElementsHint; }
    int userElementsCount() const { return m_userElementsCount; }

    Q_INVOKABLE void loadFromCdc(const QString &cdc);
    Q_INVOKABLE void parseCdcInput(const QString &cdc);
    Q_INVOKABLE void clear();
    Q_INVOKABLE int addElement(const QString &symbol, qreal x, qreal y);
    Q_INVOKABLE int addDummy(qreal x, qreal y);
    Q_INVOKABLE int addContainer(const QString &innerCdc, qreal x, qreal y);
    Q_INVOKABLE void setContainerInnerCdc(int nodeId, const QString &innerCdc);
    Q_INVOKABLE void reloadUserDefinedElements();
    Q_INVOKABLE bool beginSubcircuitEdit(int containerNodeId);
    Q_INVOKABLE bool applySubcircuitEdit();
    Q_INVOKABLE void cancelSubcircuitEdit();
    Q_INVOKABLE bool removeNode(int nodeId);
    Q_INVOKABLE bool connectNodes(int fromId, int toId);
    Q_INVOKABLE bool disconnectNodes(int fromId, int toId);
    Q_INVOKABLE void moveNode(int nodeId, qreal x, qreal y);
    Q_INVOKABLE void rearrangeNodes();
    Q_INVOKABLE void setNodeLabel(int nodeId, const QString &label);
    Q_INVOKABLE QStringList elementPalette() const;
    Q_INVOKABLE QVariantList elementPaletteEntries() const;
    Q_INVOKABLE QString tlmHelpForSymbol(const QString &symbol) const;
    Q_INVOKABLE bool tryAcceptCdc(QString *cdcOut = nullptr);

    Q_INVOKABLE void setPreviewDataRows(const QVariantList &rows);
    Q_INVOKABLE void setNumPerDecade(int n);
    Q_INVOKABLE void refreshParameters();
    Q_INVOKABLE void scheduleSimulationPreview();
    Q_INVOKABLE bool setParameterValue(int index, double value);
    Q_INVOKABLE bool setParameterValueById(const QString &id, double value);
    Q_INVOKABLE bool setParameterFixed(int index, bool fixed);
    Q_INVOKABLE bool setParameterLowerLimit(int index, double limit, bool enabled);
    Q_INVOKABLE bool setParameterUpperLimit(int index, double limit, bool enabled);
    Q_INVOKABLE bool resetParameter(int index);
    Q_INVOKABLE QVariantMap getParameterById(const QString &id) const;

signals:
    void graphChanged();
    void graphRevisionChanged();
    void selectedNodeIdChanged();
    void selectedNodeIdsChanged();
    /** Parameter list structure/default refresh (rebuild from CDC). */
    void parametersChanged();
    /** User-edited value/fixed/limit on an existing parameter row. */
    void parameterValuesChanged();
    void previewChanged();
    void subcircuitEditChanged();
    void userElementsChanged();

private:
    void syncUserElementsStatus();
    void syncFromGraphRebuild();
    void finishGraphEdit();
    void emitGraph();
    void bumpGraphRevision();
    void extractPreviewFrequencies();
    QVariantList parametersForBridge() const;
    void applySimulationResult(const QVariantMap &result);
    void mergePreviousParameterState(const QVariantList &previous);
    void syncExtendedCdcFromParameters();
    bool nodeExists(int nodeId) const;

    EisCircuitGraphCore m_graph;
    int m_selectedNodeId = 0;
    QSet<int> m_selectedNodeIds;
    bool m_useCppImpedance = true;
    QString m_statusMessage;
    bool m_circuitValid = false;
    int m_graphRevision = 0;
    QString m_basicCdc;
    QString m_extendedCdc;

    QVariantList m_parameters;
    bool m_parametersReady = false;
    QString m_pyimpspecError;
    QVariantList m_dataPreviewRows;
    QVariantList m_simPreviewRows;
    QVector<double> m_previewFrequencies;
    int m_numPerDecade = 10;
    bool m_previewBusy = false;
    bool m_useAdmittanceUnits = false;

    QTimer m_previewDebounce;
    QFutureWatcher<QVariantMap> m_simWatcher;

    bool m_subEditActive = false;
    int m_subEditContainerId = 0;
    int m_mainSelectedNodeId = 0;
    EisCircuitGraphCore m_mainGraphSnapshot;

    QString m_userElementsHint;
    int m_userElementsCount = 0;
};

} // namespace Ms
