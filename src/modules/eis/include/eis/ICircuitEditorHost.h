#pragma once

#include <QString>
#include <QVariantList>

namespace Ms {

/** Phase 9 — circuit editor modal contract (DearEIS accept_circuit). */
struct CircuitEditorSessionInput {
    QString initialCdc;
    QVariantList previewDataRows;
    int numPerDecade = 10;
};

struct CircuitEditorSessionOutput {
    bool accepted = false;
    QString extendedCdc;
};

class ICircuitEditorHost
{
public:
    virtual ~ICircuitEditorHost() = default;

    /** False when EC_EIS_DISABLE_CPP_CIRCUIT_EDITOR=1 (legacy text-only CDC). */
    virtual bool cppCircuitEditorEnabled() const = 0;

    /** Load editor state before opening EisCircuitEditorDialog. */
    virtual void prepareCircuitEditorSession(const CircuitEditorSessionInput &input) = 0;
};

} // namespace Ms
