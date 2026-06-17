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

#include "eis_circuit_editor_selftest_cases.inc"
}
