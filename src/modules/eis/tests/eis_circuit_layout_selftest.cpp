/**
 * Isolated fromCdc stack test (no QML). Exit 0 when layout has nodes.
 */
#include "EisCircuitLayout.h"

#include <QtCore/QCoreApplication>
#include <cstdio>

using namespace Ms;

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    const QVariantMap layout = EisCircuitGraph::fromCdc(QStringLiteral("R(RQ)(RQ)")).toVariantMap();
    const int nodes = layout.value(QStringLiteral("nodes")).toList().size();
    std::fprintf(stderr, "[eis.circuit.selftest] nodes=%d\n", nodes);
    std::fflush(stderr);
    return nodes > 0 ? 0 : 1;
}
