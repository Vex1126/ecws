#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

namespace Ms {
using namespace EisGraphDetail;

void EisCircuitGraphCore::walkContainerNode(int nodeId, const Node *node, QStringList &stack,
                                            QSet<int> &visited, QSet<int> &pending,
                                            QString &statusMessage, bool &circuitValid,
                                            QHash<QString, int> *labelCounters)
{
    const int numOut = node->outputs.size();
    if (awaitMultiInputJoin(nodeId, node, stack, visited, pending))
        return;
    visited.insert(nodeId);
    if (numOut <= 0) {
        statusMessage = QStringLiteral("Container is missing a connection!");
        circuitValid = false;
        if (Node *mut = findNode(nodeId))
            mut->invalid = true;
        return;
    }
    QString userToken;
    if (userContainerToken(node, &userToken)) {
        if (labelCounters) {
            if (Node *mut = findNode(nodeId))
                assignElementDisplayLabel(mut, labelCounters);
        }
        stack.append(userToken);
        walkOutputFanOut(node, stack, visited, pending, statusMessage, circuitValid,
                         labelCounters);
        return;
    }
    QString innerText = node->innerCdc.trimmed();
    if (innerText.isEmpty())
        innerText = QStringLiteral("R");
    QString parseInput = innerText;
    if (!parseInput.startsWith(QLatin1Char('[')))
        parseInput = QLatin1Char('[') + parseInput + QLatin1Char(']');
    QString err;
    const EisCdcAst innerAst = parseCdcAstTree(parseInput, &err);
    if (!err.isEmpty() || (innerAst.children.isEmpty() && innerAst.element.isEmpty())) {
        statusMessage = err.isEmpty() ? QStringLiteral("Invalid container sub-circuit") : err;
        circuitValid = false;
        if (Node *mut = findNode(nodeId))
            mut->invalid = true;
        return;
    }
    QString block = astToBasicCdc(innerAst);
    if (!block.startsWith(QLatin1Char('[')))
        block = QLatin1Char('[') + block + QLatin1Char(']');
    stack.append(QStringLiteral("("));
    stack.append(block);
    stack.append(QStringLiteral(")"));
    walkOutputFanOut(node, stack, visited, pending, statusMessage, circuitValid, labelCounters);
}

} // namespace Ms
