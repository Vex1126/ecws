#include "EisCircuitGraphCore.h"
#include "EisCircuitGraphCoreInternal.h"

#include "EisCdcAst.h"

#include "EisElementRegistry.h"

#include <QRegularExpression>

#include <algorithm>


namespace Ms {

EisCircuitGraphCore::RebuildResult EisCircuitGraphCore::rebuildCdc()
{
    RebuildResult result;
    result.statusMessage = QStringLiteral("OK");

    for (Node &n : m_nodes)
        n.invalid = false;

    QStringList stack;
    QSet<int> visited;
    QSet<int> pending;
    bool circuitValid = true;
    QString statusMessage = QStringLiteral("OK");

    QHash<QString, int> labelCounters;
    walkNodes(kWeId, stack, visited, pending, statusMessage, circuitValid, &labelCounters);

    for (Node &n : m_nodes) {
        if (n.kind == NodeKind::Element || n.kind == NodeKind::Container) {
            if (n.inputs.isEmpty() || n.outputs.isEmpty()) {
                n.invalid = true;
                result.statusMessage =
                    QStringLiteral("%1 has insufficient connections!").arg(n.label);
                return result;
            }
            if (!visited.contains(n.id)) {
                n.invalid = true;
                result.statusMessage = QStringLiteral("%1 was not visited!").arg(n.label);
                return result;
            }
        }
        if (n.kind == NodeKind::Dummy) {
            const int ni = n.inputs.size();
            const int no = n.outputs.size();
            if (ni == 1 && no == 1)
                continue;
            if (!((ni > 0 && no > 1) || (ni > 1 && no > 0))) {
                n.invalid = true;
                result.statusMessage =
                    QStringLiteral("Dummy %1 has insufficient connections (in=%2 out=%3)")
                        .arg(n.id)
                        .arg(ni)
                        .arg(no);
                return result;
            }
            if (!visited.contains(n.id)) {
                n.invalid = true;
                result.statusMessage = QStringLiteral("A dummy node was not visited!");
                return result;
            }
        }
    }

    if (!pending.isEmpty()) {
        result.statusMessage = QStringLiteral("The queue for nodes to visit is not empty!");
        return result;
    }

    QSet<int> required;
    for (const Node &n : m_nodes) {
        if (n.kind == NodeKind::Element || n.kind == NodeKind::Dummy
            || n.kind == NodeKind::Container)
            required.insert(n.id);
    }
    required.insert(kCeReId);
    if (required != visited) {
        for (int id : required) {
            if (visited.contains(id))
                continue;
            if (Node *mut = findNode(id))
                mut->invalid = true;
        }
        result.statusMessage = QStringLiteral("Disconnected node(s) detected!");
        return result;
    }

    const QString cdc = EisGraphDetail::collapseParallelCompositeTokens(stack.join(QString()));
    if (cdc.isEmpty() || cdc == QLatin1String("[]") || cdc == QLatin1String("()")) {
        result.statusMessage = QStringLiteral("Circuit is empty");
        return result;
    }

    QString err;
    const EisCdcAst check = parseCdcAstTree(cdc, &err);
    if (!err.isEmpty() || (check.children.isEmpty() && check.element.isEmpty())) {
        result.statusMessage = err.isEmpty() ? QStringLiteral("Invalid CDC") : err;
        result.basicCdc = cdc;
        return result;
    }

    result.basicCdc = cdc;
    result.valid = circuitValid;
    if (!circuitValid)
        result.statusMessage = statusMessage;
    else
        result.statusMessage = QStringLiteral("OK");
    return result;
}

QVariantMap EisCircuitGraphCore::previewLayoutFromCdc(const QString &cdc, QString *errorOut)
{
    EisCircuitGraphCore core;
    if (!core.loadFromCdc(cdc, errorOut))
        return {};

    {
        QStringList stack;
        QSet<int> visited;
        QSet<int> pending;
        QString statusMessage;
        bool circuitValid = true;
        QHash<QString, int> labelCounters;
        core.walkNodes(EisCircuitGraphCore::kWeId, stack, visited, pending, statusMessage,
                       circuitValid, &labelCounters);
    }

    QVariantList nodeList;
    for (const Node &n : core.nodes()) {
        QVariantMap m;
        m.insert(QStringLiteral("id"), n.id);
        QString label = n.label;
        if (n.kind == NodeKind::Container) {
            EisElementRegistry::ElementDef def;
            QString userLabel;
            if (!n.symbol.isEmpty() && n.symbol != QLatin1String("Ctr"))
                userLabel = n.symbol;
            else if (!n.label.isEmpty() && n.label != QLatin1String("Ctr"))
                userLabel = n.label;
            if (!userLabel.isEmpty()
                && EisElementRegistry::instance().lookup(userLabel, &def)
                && def.category == QLatin1String("user")) {
                label = userLabel;
            } else {
                QString inner = n.innerCdc;
                if (inner.startsWith(QLatin1Char('[')) && inner.endsWith(QLatin1Char(']')))
                    inner = inner.mid(1, inner.size() - 2);
                label = inner.isEmpty() ? QStringLiteral("Ctr")
                                        : QStringLiteral("Ctr (%1)").arg(inner.left(24));
            }
        }
        m.insert(QStringLiteral("label"), label);
        m.insert(QStringLiteral("kind"),
                 n.kind == NodeKind::We ? QStringLiteral("we")
                 : n.kind == NodeKind::CeRe ? QStringLiteral("cere")
                 : n.kind == NodeKind::Dummy ? QStringLiteral("dummy")
                 : n.kind == NodeKind::Container ? QStringLiteral("container")
                                                 : QStringLiteral("element"));
        m.insert(QStringLiteral("x"), n.pos.x());
        m.insert(QStringLiteral("y"), n.pos.y());
        nodeList.append(m);
    }

    QVariantList edgeList;
    QSet<QPair<int, int>> seen;
    for (const Node &n : core.nodes()) {
        for (auto it = n.outputs.cbegin(); it != n.outputs.cend(); ++it) {
            const QPair<int, int> key(n.id, it.key());
            if (seen.contains(key))
                continue;
            seen.insert(key);
            QVariantMap e;
            e.insert(QStringLiteral("from"), n.id);
            e.insert(QStringLiteral("to"), it.key());
            edgeList.append(e);
        }
    }

    QVariantMap out;
    out.insert(QStringLiteral("nodes"), nodeList);
    out.insert(QStringLiteral("edges"), edgeList);
    return out;
}

} // namespace Ms
