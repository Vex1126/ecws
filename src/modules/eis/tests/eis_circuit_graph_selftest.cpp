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

    // GE01: Parse R([RW]C) → rearrange → walk export
    {
        EisCircuitGraphCore graph;
        QString err;
        if (!graph.loadFromCdc(QStringLiteral("R([RW]C)"), &err)) {
            std::fprintf(stderr, "[GE01] load failed: %s\n", err.toUtf8().constData());
            return EXIT_FAILURE;
        }
        const auto first = graph.rebuildCdc();
        if (!first.valid || first.basicCdc != QStringLiteral("[R([RW]C)]")) {
            // walkNodes-only export (no AST shortcut)
            std::fprintf(stderr, "[GE01] first export: valid=%d cdc=%s status=%s\n",
                         first.valid ? 1 : 0, first.basicCdc.toUtf8().constData(),
                         first.statusMessage.toUtf8().constData());
            ++g_failures;
        } else {
            graph.rearrangeFromBasicCdc(first.basicCdc);
            expectBasic("GE01-rearrange", graph, QStringLiteral("RW"));
        }
    }

    // GE02: Hand-build WE → R → C → CE (first lone R auto-series, then extend)
    {
        EisCircuitGraphCore graph;
        graph.clear();
        graph.initTerminals();
        const int r = graph.addElement(QStringLiteral("R"), 100, 100);
        expectBasic("GE02-auto", graph, QStringLiteral("R"));
        graph.disconnectNodes(r, EisCircuitGraphCore::kCeReId);
        const int c = graph.addElement(QStringLiteral("C"), 200, 100);
        if (!graph.connectNodes(r, c)
            || !graph.connectNodes(c, EisCircuitGraphCore::kCeReId)) {
            std::fprintf(stderr, "[GE02] connect failed\n");
            ++g_failures;
        } else {
            expectBasic("GE02", graph, QStringLiteral("RC"));
        }
    }

    // GE03: Parse (LL) → remove one L → rewire → export [L]
    {
        EisCircuitGraphCore graph;
        graph.loadFromCdc(QStringLiteral("(LL)"));
        QVector<int> lIds;
        for (const auto &n : graph.nodes()) {
            if (n.kind == EisCircuitGraphCore::NodeKind::Element && n.symbol == QLatin1String("L"))
                lIds.append(n.id);
        }
        if (lIds.size() < 2 || !graph.removeNode(lIds.back())) {
            std::fprintf(stderr, "[GE03] remove L failed\n");
            ++g_failures;
        } else {
            QVector<int> dummyIds;
            int surviveL = lIds.front();
            for (const auto &n : graph.nodes()) {
                if (n.kind == EisCircuitGraphCore::NodeKind::Dummy)
                    dummyIds.append(n.id);
            }
            for (int id : dummyIds)
                graph.removeNode(id);
            if (!graph.connectNodes(EisCircuitGraphCore::kWeId, surviveL)
                || !graph.connectNodes(surviveL, EisCircuitGraphCore::kCeReId)) {
                std::fprintf(stderr, "[GE03] rewire failed\n");
                ++g_failures;
            } else {
                expectBasic("GE03", graph, QStringLiteral("[L]"));
            }
        }
    }

    // GE04: Dummy parallel two branches (R || C)
    {
        EisCircuitGraphCore graph;
        graph.loadFromCdc(QStringLiteral("R(RC)"));
        const auto rebuilt = graph.rebuildCdc();
        if (!rebuilt.valid || !rebuilt.basicCdc.contains(QStringLiteral("(RC)"))) {
            std::fprintf(stderr, "[GE04] %s %s\n", rebuilt.basicCdc.toUtf8().constData(),
                         rebuilt.statusMessage.toUtf8().constData());
            ++g_failures;
        } else {
            std::fprintf(stderr, "[GE04] OK %s\n", rebuilt.basicCdc.toUtf8().constData());
        }
    }

    // GE05: G12 extended → walk export retains :sol
    {
        EisCircuitGraphCore graph;
        const QString g12 = QStringLiteral(
            "R{R=53.2:sol}([R{R=325.162:ct}W]C{C=1.68E-11:dl})");
        if (!graph.loadFromCdc(g12)) {
            std::fprintf(stderr, "[GE05] load failed\n");
            ++g_failures;
        } else {
            const auto rebuilt = graph.rebuildCdc();
            if (!rebuilt.valid || !rebuilt.basicCdc.contains(QStringLiteral(":sol"))) {
                std::fprintf(stderr, "[GE05] %s %s\n", rebuilt.basicCdc.toUtf8().constData(),
                             rebuilt.statusMessage.toUtf8().constData());
                ++g_failures;
            } else {
                const int rId = findFirstElementId(graph, QStringLiteral("R"));
                graph.setNodeLabel(rId, QStringLiteral("R  "));
                const auto after = graph.rebuildCdc();
                if (!after.valid || !after.basicCdc.contains(QStringLiteral(":sol"))) {
                    std::fprintf(stderr, "[GE05-label] %s\n",
                                 after.basicCdc.toUtf8().constData());
                    ++g_failures;
                } else {
                    std::fprintf(stderr, "[GE05] OK %s\n", after.basicCdc.toUtf8().constData());
                }
            }
        }
    }

    // GE06: disconnected element marked invalid
    {
        EisCircuitGraphCore graph;
        graph.clear();
        graph.initTerminals();
        graph.addElement(QStringLiteral("R"), 100, 100);
        const auto rebuilt = graph.rebuildCdc();
        if (rebuilt.valid) {
            std::fprintf(stderr, "[GE06] expected invalid circuit\n");
            ++g_failures;
        } else {
            bool anyInvalid = false;
            for (const auto &n : graph.nodes()) {
                if (n.invalid)
                    anyInvalid = true;
            }
            if (!anyInvalid) {
                std::fprintf(stderr, "[GE06] no node marked invalid\n");
                ++g_failures;
            } else {
                std::fprintf(stderr, "[GE06] OK %s\n",
                             rebuilt.statusMessage.toUtf8().constData());
            }
        }
    }

    // R(RQ)(RQ): RQ expands to R||Q nodes (not Ctr-wrapped); CDC roundtrip keeps RQ shorthand
    {
        EisCircuitGraphCore graph;
        if (!graph.loadFromCdc(QStringLiteral("R(RQ)(RQ)"))) {
            std::fprintf(stderr, "[RQ-layout] load failed\n");
            ++g_failures;
        } else {
            int rCount = 0;
            int qCount = 0;
            int rqContainers = 0;
            for (const auto &n : graph.nodes()) {
                if (n.symbol == QLatin1String("R"))
                    ++rCount;
                if (n.symbol == QLatin1String("Q"))
                    ++qCount;
                if (n.kind == EisCircuitGraphCore::NodeKind::Container
                    && n.innerCdc.contains(QStringLiteral("RQ"), Qt::CaseInsensitive))
                    ++rqContainers;
            }
            const auto rebuilt = graph.rebuildCdc();
            const bool layoutOk = rCount >= 3 && qCount >= 2 && rqContainers == 0;
            const bool cdcOk = rebuilt.valid && rebuilt.basicCdc.contains(QStringLiteral("RQ"));
            if (!layoutOk || !cdcOk) {
                std::fprintf(stderr,
                             "[RQ-layout] r=%d q=%d rqCtr=%d valid=%d cdc=%s\n",
                             rCount, qCount, rqContainers, rebuilt.valid ? 1 : 0,
                             rebuilt.basicCdc.toUtf8().constData());
                ++g_failures;
            } else {
                std::fprintf(stderr, "[RQ-layout] OK r=%d q=%d %s\n", rCount, qCount,
                             rebuilt.basicCdc.toUtf8().constData());
            }
        }
    }

    // GE07: parenthesized sub-circuit → Container round-trip
    {
        EisCircuitGraphCore graph;
        graph.loadFromCdc(QStringLiteral("[R([RC])]"));
        const auto rebuilt = graph.rebuildCdc();
        int containerCount = 0;
        for (const auto &n : graph.nodes()) {
            if (n.kind == EisCircuitGraphCore::NodeKind::Container)
                ++containerCount;
        }
        if (!rebuilt.valid || !rebuilt.basicCdc.contains(QStringLiteral("R"))
            || !rebuilt.basicCdc.contains(QStringLiteral("RC")) || containerCount != 1) {
            std::fprintf(stderr, "[GE07] valid=%d cdc=%s containers=%d\n", rebuilt.valid ? 1 : 0,
                         rebuilt.basicCdc.toUtf8().constData(), containerCount);
            ++g_failures;
        } else {
            std::fprintf(stderr, "[GE07] OK %s\n", rebuilt.basicCdc.toUtf8().constData());
        }
    }

    // User container: [MyRC] round-trip keeps registered symbol (inner matches template)
    if (!goldenEnv.isEmpty()) {
        EisCircuitGraphCore graph;
        if (!graph.loadFromCdc(QStringLiteral("[MyRC]"))) {
            std::fprintf(stderr, "[P-user-graph] load failed\n");
            ++g_failures;
        } else {
            expectBasic("P-user-graph", graph, QStringLiteral("MyRC"));
        }

        EisCircuitGraphCore edited;
        if (!edited.loadFromCdc(QStringLiteral("[MyRC]"))) {
            std::fprintf(stderr, "[P-user-inner-edit] load failed\n");
            ++g_failures;
        } else {
            int containerId = -1;
            for (const auto &n : edited.nodes()) {
                if (n.kind == EisCircuitGraphCore::NodeKind::Container
                    && (n.label == QStringLiteral("MyRC") || n.symbol == QStringLiteral("MyRC")))
                    containerId = n.id;
            }
            if (containerId < 0) {
                std::fprintf(stderr, "[P-user-inner-edit] MyRC node missing\n");
                ++g_failures;
            } else {
                edited.setContainerInnerCdc(containerId, QStringLiteral("[R]"));
                const auto rebuilt = edited.rebuildCdc();
                if (!rebuilt.valid || rebuilt.basicCdc.contains(QStringLiteral("MyRC"))
                    || !rebuilt.basicCdc.contains(QStringLiteral("R"))) {
                    std::fprintf(stderr, "[P-user-inner-edit] %s\n",
                                 rebuilt.basicCdc.toUtf8().constData());
                    ++g_failures;
                } else {
                    std::fprintf(stderr, "[P-user-inner-edit] OK %s\n",
                                 rebuilt.basicCdc.toUtf8().constData());
                }
            }
        }
    }

    // Tlm element loads as graph node (not container)
    {
        EisCircuitGraphCore graph;
        QString loadErr;
        if (!graph.loadFromCdc(QStringLiteral("[Tlm]"), &loadErr)) {
            std::fprintf(stderr, "[Tlm-graph] load failed: %s\n", loadErr.toUtf8().constData());
            ++g_failures;
        }
        const auto rebuilt = graph.rebuildCdc();
        bool hasTlm = false;
        for (const auto &n : graph.nodes()) {
            if (n.symbol == QLatin1String("Tlm"))
                hasTlm = true;
        }
        if (!rebuilt.valid || !hasTlm || !rebuilt.basicCdc.contains(QStringLiteral("Tlm"))) {
            std::fprintf(stderr, "[Tlm-graph] valid=%d cdc=%s status=%s\n", rebuilt.valid ? 1 : 0,
                         rebuilt.basicCdc.toUtf8().constData(),
                         rebuilt.statusMessage.toUtf8().constData());
            ++g_failures;
        } else {
            std::fprintf(stderr, "[Tlm-graph] OK\n");
        }
    }

    {
        QString err;
        const QVariantMap layout =
            EisCircuitGraphCore::previewLayoutFromCdc(QStringLiteral("[R([RC])]"), &err);
        const QVariantList nodes = layout.value(QStringLiteral("nodes")).toList();
        bool hasContainerLabel = false;
        for (const QVariant &v : nodes) {
            const QString label = v.toMap().value(QStringLiteral("label")).toString();
            if (label.contains(QStringLiteral("Ctr")))
                hasContainerLabel = true;
        }
        if (nodes.isEmpty() || !hasContainerLabel) {
            std::fprintf(stderr, "[preview] empty or no Ctr: %s nodes=%d\n",
                         err.toUtf8().constData(), nodes.size());
            ++g_failures;
        } else {
            std::fprintf(stderr, "[preview] OK nodes=%d\n", nodes.size());
        }
    }

    // Phase 10: 50+ element series chain — rebuild + rearrange under 3 s
    {
        EisCircuitGraphCore graph;
        graph.clear();
        graph.initTerminals();
        int prev = EisCircuitGraphCore::kWeId;
        const auto t0 = std::chrono::steady_clock::now();
        for (int i = 0; i < 50; ++i) {
            const int id = graph.addElement(QStringLiteral("R"), 80.0 + i * 6.0, 120.0);
            if (i == 0)
                graph.disconnectNodes(id, EisCircuitGraphCore::kCeReId);
            if (id < 0 || !graph.connectNodes(prev, id)) {
                std::fprintf(stderr, "[PERF-50R] connect failed at i=%d\n", i);
                ++g_failures;
                prev = -1;
                break;
            }
            prev = id;
        }
        if (prev >= 0 && !graph.connectNodes(prev, EisCircuitGraphCore::kCeReId)) {
            std::fprintf(stderr, "[PERF-50R] CE connect failed\n");
            ++g_failures;
        }
        const auto rebuilt = graph.rebuildCdc();
        graph.rearrangeFromBasicCdc(rebuilt.basicCdc);
        const auto rebuilt2 = graph.rebuildCdc();
        const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                            std::chrono::steady_clock::now() - t0)
                            .count();
        const int nodeCount = graph.nodes().size();
        if (!rebuilt.valid || !rebuilt2.valid || nodeCount < 52) {
            std::fprintf(stderr, "[PERF-50R] invalid nodes=%d ms=%lld\n", nodeCount,
                         static_cast<long long>(ms));
            ++g_failures;
        } else if (ms > 3000) {
            std::fprintf(stderr, "[PERF-50R] slow: nodes=%d ms=%lld (limit 3000)\n", nodeCount,
                         static_cast<long long>(ms));
            ++g_failures;
        } else {
            std::fprintf(stderr, "[PERF-50R] OK nodes=%d ms=%lld cdc-len=%d\n", nodeCount,
                         static_cast<long long>(ms), rebuilt2.basicCdc.size());
        }
    }

    return g_failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
