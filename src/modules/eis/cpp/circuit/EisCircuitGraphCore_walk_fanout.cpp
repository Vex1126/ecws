#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

namespace Ms {
using namespace EisGraphDetail;

bool EisCircuitGraphCore::awaitMultiInputJoin(int nodeId, const Node *node, QStringList &stack,
                                              QSet<int> &visited, QSet<int> &pending,
                                              bool appendCloseParen)
{
    if (node->inputs.size() <= 1)
        return false;
    for (auto it = node->inputs.cbegin(); it != node->inputs.cend(); ++it) {
        if (!visited.contains(it.key())) {
            pending.insert(nodeId);
            return true;
        }
    }
    if (pending.contains(nodeId))
        return true;
    if (appendCloseParen && (stack.isEmpty() || stack.last() != QLatin1String(")")))
        stack.append(QStringLiteral(")"));
    return false;
}

void EisCircuitGraphCore::walkWeFanOut(const Node *node, QStringList &stack, QSet<int> &visited,
                                       QSet<int> &pending, QString &statusMessage,
                                       bool &circuitValid, QHash<QString, int> *labelCounters)
{
    const int numOut = node->outputs.size();
    if (numOut > 1) {
        stack.append(QStringLiteral("("));
        QSet<int> tmpPending = pending;
        for (int outId : orderedOutputIds(*node)) {
            stack.append(QStringLiteral("["));
            const int stackLen = stack.size();
            walkNodes(outId, stack, visited, pending, statusMessage, circuitValid, labelCounters);
            if (!circuitValid)
                return;
            closeBracketedParallelBranch(stack, stackLen);
        }
        for (int ident : QList<int>(pending.begin(), pending.end())) {
            if (tmpPending.contains(ident))
                continue;
            pending.remove(ident);
            walkNodes(ident, stack, visited, pending, statusMessage, circuitValid, labelCounters);
        }
        return;
    }
    for (int outId : orderedOutputIds(*node))
        walkNodes(outId, stack, visited, pending, statusMessage, circuitValid, labelCounters);
}

void EisCircuitGraphCore::walkOutputFanOut(const Node *node, QStringList &stack,
                                           QSet<int> &visited, QSet<int> &pending,
                                           QString &statusMessage, bool &circuitValid,
                                           QHash<QString, int> *labelCounters)
{
    const int numOut = node->outputs.size();
    if (numOut <= 1) {
        for (int outId : orderedOutputIds(*node))
            walkNodes(outId, stack, visited, pending, statusMessage, circuitValid, labelCounters);
        return;
    }

    const QList<int> outIds = orderedOutputIds(*node);
    bool allPassthrough = true;
    for (int outId : outIds) {
        if (!isPassthroughDummy(findNode(outId)))
            allPassthrough = false;
    }
    if (!allPassthrough)
        stack.append(QStringLiteral("("));
    QSet<int> tmpPending = pending;
    for (int outId : outIds) {
        const Node *outNode = findNode(outId);
        if (isPassthroughDummy(outNode)) {
            walkNodes(outId, stack, visited, pending, statusMessage, circuitValid, labelCounters);
            if (!circuitValid)
                return;
            continue;
        }
        stack.append(QStringLiteral("["));
        const int stackLen = stack.size();
        walkNodes(outId, stack, visited, pending, statusMessage, circuitValid, labelCounters);
        if (!circuitValid)
            return;
        closeBracketedParallelBranch(stack, stackLen);
    }
    if (!allPassthrough)
        stack.append(QStringLiteral(")"));
    for (int ident : QList<int>(pending.begin(), pending.end())) {
        if (tmpPending.contains(ident))
            continue;
        pending.remove(ident);
        walkNodes(ident, stack, visited, pending, statusMessage, circuitValid, labelCounters);
    }
}

} // namespace Ms
