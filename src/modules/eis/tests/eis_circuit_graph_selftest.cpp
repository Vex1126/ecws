/**
 * Graph ↔ CDC via walkNodes (appendix C). Uses EisCircuitGraphCore only.
 */
#include "EisCircuitGraphCore.h"
#include "EisElementRegistry.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtCore/QVariant>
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
