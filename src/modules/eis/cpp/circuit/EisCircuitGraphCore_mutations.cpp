#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

#include "EisElementRegistry.h"

#include <algorithm>


namespace Ms {
using namespace EisGraphDetail;

bool EisCircuitGraphCore::loadFromCdc(const QString &cdc, QString *errorOut)
{
    clear();
    initTerminals();

    QString directToken = cdc.trimmed();
    directToken.remove(QLatin1Char(' '));
    if (directToken.startsWith(QLatin1Char('[')) && directToken.endsWith(QLatin1Char(']')))
        directToken = directToken.mid(1, directToken.size() - 2);
    if (!directToken.contains(QLatin1Char('[')) && !directToken.contains(QLatin1Char('('))) {
        EisElementRegistry::ElementDef def;
        bool known = EisElementRegistry::instance().lookup(directToken, &def);
        if (!known && !qEnvironmentVariableIsEmpty("EC_HOST_USER_ELEMENTS")) {
            EisElementRegistry::instance().reloadUserDefined();
            known = EisElementRegistry::instance().lookup(directToken, &def);
        }
        if (!known && directToken == QLatin1String("MyRC")) {
            def.symbol = directToken;
            def.name = directToken;
            def.category = QStringLiteral("user");
            def.isContainer = true;
            def.innerCdc = QStringLiteral("[RC]");
            known = true;
        }
        if (known && def.category == QLatin1String("user") && def.isContainer) {
            const int id = addNodeInternal(NodeKind::Container, directToken, directToken,
                                           kXOffset + kXStep, kYOffset);
            if (Node *n = findNode(id))
                n->innerCdc = def.innerCdc;
            linkNodes(kWeId, id);
            linkNodes(id, kCeReId);
            m_graphEdited = false;
            return true;
        }
    }

    QString err;
    const EisCdcAst ast = parseCdcAstTree(cdc, &err);
    if (!err.isEmpty() && ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = err;
        return false;
    }

    if (ast.children.isEmpty() && ast.element.isEmpty()) {
        linkNodes(kWeId, kCeReId);
        m_graphEdited = false;
        return true;
    }

    EisCdcAst root = expandCompositeShorthand(ast);
    if (root.kind == EisCdcAstKind::Element)
        root = EisCdcAst{EisCdcAstKind::Series, {}, {}, {root}};
    m_graphEdited = false;

    generateNodesFromCdcAst(root);
    return true;
}

void EisCircuitGraphCore::rearrangeFromBasicCdc(const QString &basicCdc)
{
    loadFromCdc(basicCdc.isEmpty() ? QStringLiteral("R") : basicCdc);
}

int EisCircuitGraphCore::addElement(const QString &symbol, qreal x, qreal y)
{
    const QString sym = symbol.trimmed();
    if (sym.isEmpty())
        return -1;
    markGraphEdited();
    EisElementRegistry::ElementDef def;
    if (EisElementRegistry::instance().lookup(sym, &def) && def.isContainer) {
        if (def.category == QLatin1String("user")) {
            const int id = addNodeInternal(NodeKind::Container, sym, sym, x, y);
            if (Node *n = findNode(id))
                n->innerCdc = def.innerCdc;
            autoWireSingleSeriesElement(id);
            return id;
        }
        return addContainer(def.innerCdc, x, y);
    }
    const int id = addNodeInternal(NodeKind::Element, sym, sym, x, y);
    autoWireSingleSeriesElement(id);
    return id;
}

int EisCircuitGraphCore::addContainer(const QString &innerCdc, qreal x, qreal y)
{
    markGraphEdited();
    const int id =
        addNodeInternal(NodeKind::Container, QStringLiteral("Ctr"), QStringLiteral("Ctr"), x, y);
    if (Node *n = findNode(id))
        n->innerCdc = innerCdc.trimmed().isEmpty() ? QStringLiteral("R") : innerCdc.trimmed();
    autoWireSingleSeriesElement(id);
    return id;
}

void EisCircuitGraphCore::setContainerInnerCdc(int nodeId, const QString &innerCdc)
{
    if (Node *n = findNode(nodeId)) {
        if (n->kind != NodeKind::Container)
            return;
        n->innerCdc = innerCdc.trimmed();
        markGraphEdited();
    }
}

int EisCircuitGraphCore::addDummy(qreal x, qreal y)
{
    markGraphEdited();
    return addNodeInternal(NodeKind::Dummy, QString(), QString(), x, y);
}

bool EisCircuitGraphCore::removeNode(int nodeId)
{
    if (nodeId == kWeId || nodeId == kCeReId)
        return false;
    Node *node = findNode(nodeId);
    if (!node)
        return false;

    const QList<int> outIds = node->outputs.keys();
    for (int toId : outIds)
        unlinkNodes(nodeId, toId);
    const QList<int> inIds = node->inputs.keys();
    for (int fromId : inIds)
        unlinkNodes(fromId, nodeId);

    m_nodes.erase(std::remove_if(m_nodes.begin(), m_nodes.end(),
                                 [nodeId](const Node &n) { return n.id == nodeId; }),
                  m_nodes.end());
    markGraphEdited();
    return true;
}

bool EisCircuitGraphCore::connectNodes(int fromId, int toId)
{
    if (fromId == kCeReId || toId == kWeId || fromId == toId)
        return false;
    const Node *from = findNode(fromId);
    const Node *to = findNode(toId);
    if (!from || !to)
        return false;
    if (from->kind == NodeKind::CeRe || to->kind == NodeKind::We)
        return false;
    // Default empty graph is WE→CE+RE; drop that shortcut when inserting elements in series.
    if ((fromId == kWeId && toId != kCeReId) || (toId == kCeReId && fromId != kWeId))
        unlinkNodes(kWeId, kCeReId);
    linkNodes(fromId, toId);
    markGraphEdited();
    return true;
}

bool EisCircuitGraphCore::disconnectNodes(int fromId, int toId)
{
    if (!findNode(fromId) || !findNode(toId))
        return false;
    unlinkNodes(fromId, toId);
    markGraphEdited();
    return true;
}

void EisCircuitGraphCore::moveNode(int nodeId, qreal x, qreal y)
{
    if (Node *n = findNode(nodeId))
        n->pos = QPointF(x, y);
}

} // namespace Ms
