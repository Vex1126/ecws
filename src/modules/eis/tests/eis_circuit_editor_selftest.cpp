/**
 * Circuit editor facade (QObject + optional pyimpspec bridge). No QML.
 */
#include "EisCircuitEditor.h"
#include "EisCircuitGraphCore.h"
#include "EisPyimpspecBridge.h"

#include <QtCore/QCoreApplication>
#include <cstdio>
#include <cstdlib>

static bool acceptBasicContains(Ms::EisCircuitEditor &editor, const QString &needle, QString *out = nullptr)
{
    QString cdc;
    if (!editor.tryAcceptCdc(&cdc)) {
        std::fprintf(stderr, "accept failed: %s\n", editor.statusMessage().toUtf8().constData());
        return false;
    }
    if (!cdc.contains(needle)) {
        std::fprintf(stderr, "unexpected cdc: %s needle: %s\n", cdc.toUtf8().constData(),
                     needle.toUtf8().constData());
        return false;
    }
    if (out)
        *out = cdc;
    return true;
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

#if defined(MS_EIS_FORCE_CPP_IMPEDANCE)
    {
        Ms::EisCircuitEditor probe;
        if (probe.pyimpspecAvailable()) {
            std::fprintf(stderr,
                         "[release-packaging] pyimpspec must not be available when "
                         "MS_EIS_FORCE_CPP_IMPEDANCE is defined\n");
            return EXIT_FAILURE;
        }
        probe.loadFromCdc(QStringLiteral("[RC]"));
        probe.refreshParameters();
        if (!probe.parametersReady()) {
            std::fprintf(stderr, "[release-packaging] C++ parameters failed: %s\n",
                         probe.pyimpspecError().toUtf8().constData());
            return EXIT_FAILURE;
        }
        probe.scheduleSimulationPreview();
        if (probe.simPreviewRows().isEmpty()) {
            std::fprintf(stderr, "[release-packaging] C++ sim preview produced no rows\n");
            return EXIT_FAILURE;
        }
        std::fprintf(stderr, "[release-packaging] C++ impedance OK (no pyimpspec, no env vars)\n");
    }
#endif

    Ms::EisCircuitEditor editor;

    editor.loadFromCdc(QStringLiteral("R(RQ)(RQ)"));
    QString rqCdc;
    if (!acceptBasicContains(editor, QStringLiteral("RQ"), &rqCdc))
        return EXIT_FAILURE;

    editor.rearrangeNodes();
    if (!acceptBasicContains(editor, QStringLiteral("RQ"), &rqCdc))
        return EXIT_FAILURE;

    // Parse button path: R(RQ)(RQ) → (C[RW]) must replace graph + bump revision.
    {
        const int revBefore = editor.graphRevision();
        const int nodesBefore = editor.nodes().size();
        editor.parseCdcInput(QStringLiteral("(C[RW])"));
        if (editor.graphRevision() <= revBefore) {
            std::fprintf(stderr, "[parse-cdc] graphRevision did not bump (%d -> %d)\n", revBefore,
                         editor.graphRevision());
            return EXIT_FAILURE;
        }
        if (!editor.circuitValid()) {
            std::fprintf(stderr, "[parse-cdc] invalid: %s\n",
                         editor.statusMessage().toUtf8().constData());
            return EXIT_FAILURE;
        }
        if (editor.basicCdc().contains(QStringLiteral("RQ"))) {
            std::fprintf(stderr, "[parse-cdc] basic still contains RQ: %s\n",
                         editor.basicCdc().toUtf8().constData());
            return EXIT_FAILURE;
        }
        if (!editor.basicCdc().contains(QStringLiteral("C"))
            || !editor.basicCdc().contains(QStringLiteral("RW"))) {
            std::fprintf(stderr, "[parse-cdc] basic missing C/RW: %s\n",
                         editor.basicCdc().toUtf8().constData());
            return EXIT_FAILURE;
        }
        if (editor.nodes().size() == nodesBefore) {
            std::fprintf(stderr, "[parse-cdc] node count unchanged (%d)\n", nodesBefore);
            return EXIT_FAILURE;
        }
        std::fprintf(stderr, "[parse-cdc] OK basic=%s nodes=%d rev=%d\n",
                     editor.basicCdc().toUtf8().constData(), editor.nodes().size(),
                     editor.graphRevision());
    }

    editor.loadFromCdc(QStringLiteral(""));
    if (editor.circuitValid()) {
        std::fprintf(stderr, "empty CDC should not be valid\n");
        return EXIT_FAILURE;
    }

    editor.loadFromCdc(QStringLiteral("[Xx]"));
    if (editor.circuitValid()) {
        std::fprintf(stderr, "unknown element should not be valid\n");
        return EXIT_FAILURE;
    }

    editor.loadFromCdc(QStringLiteral("[RC]"));
    editor.refreshParameters();
    if (!editor.parametersReady()) {
        std::fprintf(stderr, "C++ parameters not ready: %s\n",
                     editor.pyimpspecError().toUtf8().constData());
        return EXIT_FAILURE;
    }
    editor.scheduleSimulationPreview();
    if (editor.simPreviewRows().isEmpty()) {
        std::fprintf(stderr, "C++ sim preview produced no rows\n");
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "C++ preview rows=%d\n", editor.simPreviewRows().size());

    editor.clear();
    editor.loadFromCdc(QStringLiteral("[RC]"));
    editor.setPreviewDataRows({});
    editor.refreshParameters();
    if (!editor.parametersReady()) {
        std::fprintf(stderr, "[no-data-preview] parameters not ready\n");
        return EXIT_FAILURE;
    }
    editor.scheduleSimulationPreview();
    if (editor.simPreviewRows().isEmpty()) {
        std::fprintf(stderr, "[no-data-preview] expected default frequency line\n");
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "[no-data-preview] OK rows=%d\n", editor.simPreviewRows().size());

    if (Ms::EisPyimpspecBridge::instance().isAvailable()) {
        editor.loadFromCdc(QStringLiteral("R(RQ)(RQ)"));
        editor.refreshParameters();
        if (!editor.parametersReady()) {
            std::fprintf(stderr, "pyimpspec parameters not ready: %s\n",
                         editor.pyimpspecError().toUtf8().constData());
            return EXIT_FAILURE;
        }
        std::fprintf(stderr, "pyimpspec parameters count=%d\n", editor.parameters().size());
    } else {
        std::fprintf(stderr, "pyimpspec not available, skipping parameter bridge: %s\n",
                     Ms::EisPyimpspecBridge::instance().lastError().toUtf8().constData());
    }

    editor.clear();
    editor.loadFromCdc(rqCdc);
    if (!acceptBasicContains(editor, QStringLiteral("RQ")))
        return EXIT_FAILURE;

    // First added element gets id=1; selectNode must accept it (regression: id<=0 guard broke delete)
    editor.clear();
    const int loneR = editor.addElement(QStringLiteral("R"), 100, 100);
    if (loneR != 1) {
        std::fprintf(stderr, "expected first element id=1 got %d\n", loneR);
        return EXIT_FAILURE;
    }
    editor.selectNode(loneR, false);
    if (editor.selectedNodeId() != loneR || editor.selectedNodeIds().size() != 1) {
        std::fprintf(stderr, "selectNode id=1 failed sel=%d count=%d\n", editor.selectedNodeId(),
                     editor.selectedNodeIds().size());
        return EXIT_FAILURE;
    }
    if (!editor.removeNode(loneR)) {
        std::fprintf(stderr, "removeNode id=1 failed\n");
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "[delete-first-node] OK\n");

    // Hand-built WE→R→C→CE must export via walkNodes (not parse-only AST path)
    editor.clear();
    const int rId = editor.addElement(QStringLiteral("R"), 120, 120);
    editor.disconnectNodes(rId, Ms::EisCircuitGraphCore::kCeReId);
    const int cId = editor.addElement(QStringLiteral("C"), 220, 120);
    if (!editor.connectNodes(rId, cId)
        || !editor.connectNodes(cId, Ms::EisCircuitGraphCore::kCeReId)) {
        std::fprintf(stderr, "hand-build connect failed\n");
        return EXIT_FAILURE;
    }
    if (!editor.circuitValid() || !editor.basicCdc().contains(QStringLiteral("RC"))) {
        std::fprintf(stderr, "hand-build expected basic [RC], got %s\n",
                     editor.basicCdc().toUtf8().constData());
        return EXIT_FAILURE;
    }

    editor.clear();
    const int ctrId = editor.addContainer(QStringLiteral("[RC]"), 160, 120);
    if (ctrId < 0) {
        std::fprintf(stderr, "container add failed\n");
        return EXIT_FAILURE;
    }
    if (!editor.circuitValid()) {
        std::fprintf(stderr, "container circuit invalid: %s\n",
                     editor.statusMessage().toUtf8().constData());
        return EXIT_FAILURE;
    }
    const QString ctrCdc = editor.basicCdc();
    if (!ctrCdc.contains(QLatin1Char('(')) || !ctrCdc.contains(QStringLiteral("[RC]"))) {
        std::fprintf(stderr, "container CDC unexpected: %s\n", ctrCdc.toUtf8().constData());
        return EXIT_FAILURE;
    }
    editor.setContainerInnerCdc(ctrId, QStringLiteral("[R]"));
    if (!editor.circuitValid() || !editor.basicCdc().contains(QStringLiteral("R"))) {
        std::fprintf(stderr, "container inner update failed: %s\n",
                     editor.basicCdc().toUtf8().constData());
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "container OK cdc=%s\n", editor.basicCdc().toUtf8().constData());

    editor.clear();
    editor.loadFromCdc(QStringLiteral("[R([RC])]"));
    if (!editor.circuitValid() || !editor.basicCdc().contains(QStringLiteral("R"))) {
        std::fprintf(stderr, "paren import failed: %s\n",
                     editor.basicCdc().toUtf8().constData());
        return EXIT_FAILURE;
    }

    editor.clear();
    editor.loadFromCdc(QStringLiteral("[Tlm]"));
    editor.refreshParameters();
    if (!editor.parametersReady()) {
        std::fprintf(stderr, "[Tlm-editor] parameters not ready: %s\n",
                     editor.pyimpspecError().toUtf8().constData());
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "[Tlm-editor] params=%d\n", editor.parameters().size());

    editor.clear();
    const int subCtr = editor.addContainer(QStringLiteral("[RC]"), 100, 100);
    if (!editor.connectNodes(Ms::EisCircuitGraphCore::kWeId, subCtr)
        || !editor.connectNodes(subCtr, Ms::EisCircuitGraphCore::kCeReId)) {
        std::fprintf(stderr, "subcircuit setup connect failed\n");
        return EXIT_FAILURE;
    }
    if (!editor.beginSubcircuitEdit(subCtr)) {
        std::fprintf(stderr, "beginSubcircuitEdit failed\n");
        return EXIT_FAILURE;
    }
    if (!editor.circuitValid() || !editor.basicCdc().contains(QStringLiteral("RC"))) {
        std::fprintf(stderr, "subcircuit inner invalid: %s\n",
                     editor.basicCdc().toUtf8().constData());
        return EXIT_FAILURE;
    }
    if (!editor.applySubcircuitEdit()) {
        std::fprintf(stderr, "applySubcircuitEdit failed: %s\n",
                     editor.statusMessage().toUtf8().constData());
        return EXIT_FAILURE;
    }
    if (!editor.circuitValid() || !editor.basicCdc().contains(QStringLiteral("RC"))) {
        std::fprintf(stderr, "subcircuit apply cdc=%s\n", editor.basicCdc().toUtf8().constData());
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "subcircuit edit OK cdc=%s\n", editor.basicCdc().toUtf8().constData());

    editor.clear();
    editor.loadFromCdc(QStringLiteral("[RC]"));
    const int r2 = editor.addElement(QStringLiteral("R"), 300, 120);
    const int r3 = editor.addElement(QStringLiteral("R"), 400, 120);
    if (r2 < 0 || r3 < 0) {
        std::fprintf(stderr, "multi-select setup failed\n");
        return EXIT_FAILURE;
    }
    editor.selectNode(r2, false);
    editor.selectNode(r3, true);
    if (editor.selectedNodeIds().size() != 2) {
        std::fprintf(stderr, "multi-select expected 2 selected got %d\n",
                     editor.selectedNodeIds().size());
        return EXIT_FAILURE;
    }
    if (editor.removeSelectedNodes() < 2) {
        std::fprintf(stderr, "multi-select remove failed\n");
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "multi-select OK\n");

    {
        const QString repoRoot = qgetenv("EC_EIS_GOLDEN_DIR").isEmpty()
                                     ? QString()
                                     : QString::fromUtf8(qgetenv("EC_EIS_GOLDEN_DIR"));
        if (!repoRoot.isEmpty()) {
            const QString userJson = repoRoot
                                     + QStringLiteral("/src/modules/eis/scripts/user_defined_elements.json.example");
            qputenv("EC_HOST_USER_ELEMENTS", userJson.toUtf8());
            editor.reloadUserDefinedElements();
            editor.clear();
            editor.loadFromCdc(QStringLiteral("[MyRC]"));
            if (!editor.circuitValid()) {
                std::fprintf(stderr, "[user-element] invalid: %s\n",
                             editor.statusMessage().toUtf8().constData());
                return EXIT_FAILURE;
            }
            editor.refreshParameters();
            if (!editor.parametersReady()) {
                std::fprintf(stderr, "[user-element] parameters not ready\n");
                return EXIT_FAILURE;
            }
            editor.scheduleSimulationPreview();
            if (editor.simPreviewRows().isEmpty()) {
                std::fprintf(stderr, "[user-element] sim preview empty\n");
                return EXIT_FAILURE;
            }
            std::fprintf(stderr, "[user-element] OK cdc=%s rows=%d\n",
                         editor.basicCdc().toUtf8().constData(), editor.simPreviewRows().size());
            if (!editor.basicCdc().contains(QStringLiteral("MyRC"))) {
                std::fprintf(stderr, "[user-element] expected MyRC in basic cdc\n");
                return EXIT_FAILURE;
            }
        }
    }

    return EXIT_SUCCESS;
}
