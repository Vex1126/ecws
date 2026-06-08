/**
 * CDC parser golden (appendix B) — driven by golden/cdc/cases.json.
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
        std::fprintf(stderr, "[cdc-ast] cannot find golden/manifest.json\n");
        return EXIT_FAILURE;
    }

    const int failures = Ms::runEisGoldenManifest(root, Ms::EisGoldenKind::CdcParse);
    return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
