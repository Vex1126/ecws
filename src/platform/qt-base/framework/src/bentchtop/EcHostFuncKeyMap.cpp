#include "EcHostFuncKeyMap.h"

namespace ec_host {

bool funcKeyToL1Permission(const QString& funcKey, QString* categoryOut, QString* permKeyOut)
{
    if (!categoryOut || !permKeyOut)
        return false;

    const QString key = funcKey.trimmed();
    if (key.isEmpty())
        return false;

    struct MapEntry {
        const char* funcKey;
        const char* category;
        const char* permKey;
    };

    static const MapEntry kMap[] = {
        { "nav.user", "systemSettings", "userManagement" },
        { "nav.settings", "systemSettings", "systemConfig" },
        { "nav.log", "systemSettings", "logViewExport" },
        { "nav.audit", "auditLog", "read" },
        { "nav.license", "systemSettings", "softwareUpgrade" },
        { "nav.tune_calib", "instrumentControl", "tuningCalibration" },
        { "nav.ms_acquire_core", "sequenceOperation", "startStopSequence" },
        { "nav.process_core", "dataManagement", "manageDataFile" },
        { "nav.ms_core", "methodEdit", "quantitativeMethod" },
    };

    for (const MapEntry& entry : kMap) {
        if (key == QLatin1String(entry.funcKey)) {
            *categoryOut = QString::fromLatin1(entry.category);
            *permKeyOut = QString::fromLatin1(entry.permKey);
            return true;
        }
    }

    // Shell/home/help entries: no explicit L1 permission — caller treats as authenticated-only.
    return false;
}

} // namespace ec_host
