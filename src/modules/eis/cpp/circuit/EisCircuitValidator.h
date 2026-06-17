#pragma once

#include <QString>

namespace Ms {

struct EisCircuitValidatorOptions {
    bool probeImpedance = true;
};

/** Phase 5 — parse + optional probe-frequency impedance (DearEIS process_cdc). */
class EisCircuitValidator
{
public:
    static bool validate(const QString &cdc, QString *errorOut = nullptr,
                         const EisCircuitValidatorOptions &options = EisCircuitValidatorOptions());
};

} // namespace Ms
