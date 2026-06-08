/**
 * Appendix B/C JSON golden gate (golden/cdc/cases.json).
 */
#include "EisGoldenJson.h"

#include "EisElementRegistry.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <cstdio>
#include <cstdlib>

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    const QString root = Ms::resolveEisGoldenRepoRoot();
    if (root.isEmpty()) {
        std::fprintf(stderr, "[golden-json] cannot find golden/manifest.json (set EC_EIS_GOLDEN_DIR)\n");
        return EXIT_FAILURE;
    }

    const QString userJson =
        root + QStringLiteral("/src/modules/eis/scripts/user_defined_elements.json.example");
    qputenv("EC_HOST_USER_ELEMENTS", userJson.toUtf8());
    Ms::EisElementRegistry::instance().reloadUserDefined();

    const int failures = Ms::runEisGoldenManifest(root, Ms::EisGoldenKind::All);
    if (failures == 0)
        std::fprintf(stderr, "[golden-json] OK repo=%s\n", root.toUtf8().constData());
    return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
