#pragma once

#include "EisCdcAst.h"

#include <QHash>
#include <QPointF>
#include <QSet>
#include <QString>
#include <QStringList>
#include <QVector>

namespace Ms {

/** Graph ↔ basic CDC (DearEIS parser.py walk_nodes / circuit_to_nodes), no UI/Qt bridge. */
class EisCircuitGraphCore
{
public:
    EisCircuitGraphCore() = default;
    EisCircuitGraphCore(const EisCircuitGraphCore &) = default;
    EisCircuitGraphCore &operator=(const EisCircuitGraphCore &) = default;

    enum class NodeKind { We, CeRe, Element, Dummy, Container };

    struct Node {
        int id = 0;
        QString label;
        /** Optional user suffix (DearEIS element label); display is symbol_userLabel or symbol_N. */
        QString userLabel;
        QString symbol;
        QString innerCdc;
        QString extendedSuffix;
        QPointF pos;
        NodeKind kind = NodeKind::Element;
        bool invalid = false;
        QHash<int, int> outputs;
        QVector<int> outputOrder;
        QHash<int, int> inputs;
    };

    struct RebuildResult {
        bool valid = false;
        QString statusMessage;
        QString basicCdc;
    };

    static constexpr int kWeId = -999999;
    static constexpr int kCeReId = 999999;

    void clear();
    void initTerminals();
    bool loadFromCdc(const QString &cdc, QString *errorOut = nullptr);
    RebuildResult rebuildCdc();

    int addElement(const QString &symbol, qreal x, qreal y);
    int addContainer(const QString &innerCdc, qreal x, qreal y);
    int addDummy(qreal x, qreal y);
    bool removeNode(int nodeId);
    bool connectNodes(int fromId, int toId);
    bool disconnectNodes(int fromId, int toId);
    void moveNode(int nodeId, qreal x, qreal y);
    void rearrangeFromBasicCdc(const QString &basicCdc);

    const QVector<Node> &nodes() const { return m_nodes; }
    bool graphEditedSinceLoad() const { return m_graphEdited; }
    void setNodeLabel(int nodeId, const QString &label);
    void setContainerInnerCdc(int nodeId, const QString &innerCdc);

    static QVariantMap previewLayoutFromCdc(const QString &cdc, QString *errorOut = nullptr);

private:
    Node *findNode(int id);
    const Node *findNode(int id) const;
    int addNodeInternal(NodeKind kind, const QString &label, const QString &symbol, qreal x, qreal y);
    void linkNodes(int fromId, int toId);
    void unlinkNodes(int fromId, int toId);
    void autoWireSingleSeriesElement(int middleNodeId);
    int generateNodesFromCdcAst(const EisCdcAst &root);
    void walkNodes(int nodeId, QStringList &stack, QSet<int> &visited, QSet<int> &pending,
                   QString &statusMessage, bool &circuitValid,
                   QHash<QString, int> *labelCounters = nullptr);
    bool awaitMultiInputJoin(int nodeId, const Node *node, QStringList &stack, QSet<int> &visited,
                             QSet<int> &pending, bool appendCloseParen = true);
    void walkWeFanOut(const Node *node, QStringList &stack, QSet<int> &visited, QSet<int> &pending,
                      QString &statusMessage, bool &circuitValid,
                      QHash<QString, int> *labelCounters = nullptr);
    void walkOutputFanOut(const Node *node, QStringList &stack, QSet<int> &visited,
                          QSet<int> &pending, QString &statusMessage, bool &circuitValid,
                          QHash<QString, int> *labelCounters = nullptr);
    void walkContainerNode(int nodeId, const Node *node, QStringList &stack, QSet<int> &visited,
                           QSet<int> &pending, QString &statusMessage, bool &circuitValid,
                           QHash<QString, int> *labelCounters = nullptr);

    void markGraphEdited();

    QVector<Node> m_nodes;
    int m_nextElementId = 0;
    int m_nextDummyId = -2;
    bool m_graphEdited = false;

    static constexpr qreal kNodeWidth = 30.0;
    static constexpr qreal kNodeHeight = 27.0;
    static constexpr qreal kGapX = 48.0;
    static constexpr qreal kGapY = 52.0;
    static constexpr qreal kXOffset = 24.0;
    static constexpr qreal kYOffset = 24.0;
    static constexpr qreal kXStep = kNodeWidth + kGapX;
    static constexpr qreal kYStep = kNodeHeight + kGapY;
};

} // namespace Ms
