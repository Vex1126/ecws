#pragma once

#include <QString>

namespace Ms {

enum class EisGoldenKind {
    CdcParse,
    GraphRoundtrip,
    ValidateCdc,
    CdcProbe,
    All,
};

/** Run golden/manifest.json cases; returns failure count. */
int runEisGoldenManifest(const QString &repoRoot, EisGoldenKind filter = EisGoldenKind::All);

/** Resolve repo root: EC_EIS_GOLDEN_DIR, or walk up from applicationDirPath. */
QString resolveEisGoldenRepoRoot();

} // namespace Ms
