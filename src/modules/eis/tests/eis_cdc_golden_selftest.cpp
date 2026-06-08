/**
 * Appendix B/C graph + validate golden — driven by golden/cdc/cases.json.
 */
#include "EisGoldenJson.h"

#include <QtCore/QCoreApplication>
#include <cstdio>
#include <cstdlib>

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    const QString root = Ms::resolveEisGoldenRepoRoot();
    if (root.isEmpty()) {
        std::fprintf(stderr, "[cdc-golden] cannot find golden/manifest.json\n");
        return EXIT_FAILURE;
    }

    int failures = Ms::runEisGoldenManifest(root, Ms::EisGoldenKind::GraphRoundtrip);
    failures += Ms::runEisGoldenManifest(root, Ms::EisGoldenKind::ValidateCdc);
    failures += Ms::runEisGoldenManifest(root, Ms::EisGoldenKind::CdcProbe);
    return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
