/**
 * Graph ↔ CDC via walkNodes (appendix C). Uses EisCircuitGraphCore only.
 */
#include "EisCircuitGraphCore.h"
#include "EisElementRegistry.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtCore/QSet>
#include <QtCore/QVector>
#include <chrono>
#include <cstdio>
#include <cstdlib>

using namespace Ms;

static int g_failures = 0;

static void expectBasic(const char *id, EisCircuitGraphCore &graph, const QString &expectContains)
{
    const auto rebuilt = graph.rebuildCdc();
    if (!rebuilt.valid) {
        std::fprintf(stderr, "[%s] invalid: %s\n", id, rebuilt.statusMessage.toUtf8().constData());
        ++g_failures;
        return;
    }
    if (!rebuilt.basicCdc.contains(expectContains)) {
        std::fprintf(stderr, "[%s] got %s expected contains %s\n", id,
                     rebuilt.basicCdc.toUtf8().constData(), expectContains.toUtf8().constData());
        ++g_failures;
        return;
    }
    std::fprintf(stderr, "[%s] OK %s\n", id, rebuilt.basicCdc.toUtf8().constData());
}

static int findFirstElementId(const EisCircuitGraphCore &graph, const QString &symbol)
{
    for (const auto &n : graph.nodes()) {
        if (n.kind == EisCircuitGraphCore::NodeKind::Element && n.symbol == symbol)
            return n.id;
    }
    return 0;
}

static void expectConnectedGraph(const char *id, EisCircuitGraphCore &graph)
{
    QSet<int> visited;
    QVector<int> queue;
    queue.append(EisCircuitGraphCore::kWeId);
    visited.insert(EisCircuitGraphCore::kWeId);

    const auto findNodeById = [&](int id) -> const EisCircuitGraphCore::Node * {
        for (const auto &n : graph.nodes()) {
            if (n.id == id)
                return &n;
        }
        return nullptr;
    };

    const auto visit = [&](int fromId) {
        const EisCircuitGraphCore::Node *from = findNodeById(fromId);
        if (!from)
            return;
        for (auto it = from->outputs.cbegin(); it != from->outputs.cend(); ++it) {
            if (!visited.contains(it.key())) {
                visited.insert(it.key());
                queue.append(it.key());
            }
        }
        for (auto it = from->inputs.cbegin(); it != from->inputs.cend(); ++it) {
            if (!visited.contains(it.key())) {
                visited.insert(it.key());
                queue.append(it.key());
            }
        }
    };

    for (int qi = 0; qi < queue.size(); ++qi)
        visit(queue.at(qi));

    int elementCount = 0;
    for (const auto &n : graph.nodes()) {
        if (n.kind == EisCircuitGraphCore::NodeKind::Element)
            ++elementCount;
        if ((n.kind == EisCircuitGraphCore::NodeKind::Element
             || n.kind == EisCircuitGraphCore::NodeKind::CeRe)
            && !visited.contains(n.id)) {
            std::fprintf(stderr, "[%s] disconnected node id=%d label=%s\n", id, n.id,
                         n.label.toUtf8().constData());
            ++g_failures;
            return;
        }
    }
    if (elementCount < 3) {
        std::fprintf(stderr, "[%s] too few elements: %d\n", id, elementCount);
        ++g_failures;
        return;
    }
    std::fprintf(stderr, "[%s] connected elements=%d\n", id, elementCount);
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    const QByteArray goldenEnv = qgetenv("EC_EIS_GOLDEN_DIR");
    if (!goldenEnv.isEmpty()) {
        const QString userJson = QString::fromUtf8(goldenEnv)
                                 + QStringLiteral("/src/modules/eis/scripts/user_defined_elements.json.example");
        qputenv("EC_HOST_USER_ELEMENTS", userJson.toUtf8());
        EisElementRegistry::instance().reloadUserDefined();
    }

#include "eis_circuit_graph_selftest_cases.inc"
}
