#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

namespace Ms {
using namespace EisGraphDetail;

void EisCircuitGraphCore::walkNodes(int nodeId, QStringList &stack, QSet<int> &visited,
                                    QSet<int> &pending, QString &statusMessage,
                                    bool &circuitValid, QHash<QString, int> *labelCounters)
{
    const Node *node = findNode(nodeId);
    if (!node)
        return;

    if (visited.contains(nodeId))
        return;

    const int numOut = node->outputs.size();

    if (nodeId == kWeId) {
        if (numOut <= 0) {
            statusMessage = QStringLiteral("WE is not connected to anything!");
            circuitValid = false;
            if (Node *we = findNode(kWeId))
                we->invalid = true;
            return;
        }
        if (node->outputs.contains(kCeReId)) {
            statusMessage = QStringLiteral("WE is shorted to CE+RE!");
            circuitValid = false;
            if (Node *we = findNode(kWeId))
                we->invalid = true;
            if (Node *ce = findNode(kCeReId))
                ce->invalid = true;
            return;
        }
        stack.append(QStringLiteral("["));
        walkWeFanOut(node, stack, visited, pending, statusMessage, circuitValid, labelCounters);
        return;
    }

    if (nodeId == kCeReId) {
        const int numIn = node->inputs.size();
        if (numIn > 1) {
            if (awaitMultiInputJoin(nodeId, node, stack, visited, pending, false))
                return;
            if (!stack.isEmpty() && stack.last() == QLatin1String("("))
                stack.removeLast();
            else if (stack.isEmpty() || stack.last() != QLatin1String(")"))
                stack.append(QStringLiteral(")"));
        }
        visited.insert(nodeId);
        stack.append(QStringLiteral("]"));
        return;
    }

    if (node->kind == NodeKind::Container) {
        walkContainerNode(nodeId, node, stack, visited, pending, statusMessage, circuitValid,
                          labelCounters);
        return;
    }

    if (node->kind == NodeKind::Element) {
        if (awaitMultiInputJoin(nodeId, node, stack, visited, pending))
            return;
        visited.insert(nodeId);
        if (labelCounters) {
            if (Node *mut = findNode(nodeId))
                assignElementDisplayLabel(mut, labelCounters);
        }
        if (numOut <= 0) {
            statusMessage = QStringLiteral("%1 is missing a connection!").arg(node->label);
            circuitValid = false;
            if (Node *mut = findNode(nodeId))
                mut->invalid = true;
            return;
        }
        stack.append(node->symbol + node->extendedSuffix);
        walkOutputFanOut(node, stack, visited, pending, statusMessage, circuitValid, labelCounters);
        return;
    }

    if (node->kind == NodeKind::Dummy) {
        const int numIn = node->inputs.size();
        if (numIn == 1 && numOut == 1) {
            visited.insert(nodeId);
            stack.append(QStringLiteral("("));
            for (int outId : orderedOutputIds(*node))
                walkNodes(outId, stack, visited, pending, statusMessage, circuitValid,
                          labelCounters);
            if (!circuitValid)
                return;
            stack.append(QStringLiteral(")"));
            return;
        }
        if (!((numIn > 0 && numOut > 1) || (numIn > 1 && numOut > 0))) {
            statusMessage = QStringLiteral("A dummy node has insufficient connections!");
            circuitValid = false;
            if (Node *mut = findNode(nodeId))
                mut->invalid = true;
            return;
        }
        if (awaitMultiInputJoin(nodeId, node, stack, visited, pending))
            return;
        visited.insert(nodeId);
        walkOutputFanOut(node, stack, visited, pending, statusMessage, circuitValid, labelCounters);
    }
}

} // namespace Ms
