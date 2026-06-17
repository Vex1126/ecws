#pragma once

#include <QPointF>
#include <QString>
#include <QVariantMap>
#include <QVector>

namespace Ms {

struct EisCircuitNode {
    int id = 0;
    QString label;
    QPointF pos;
};

struct EisCircuitEdge {
    int fromId = 0;
    int toId = 0;
};

struct EisCircuitGraph {
    QVector<EisCircuitNode> nodes;
    QVector<EisCircuitEdge> edges;

    static EisCircuitGraph fromCdc(const QString &cdc, QString *errorOut = nullptr);
    QVariantMap toVariantMap() const;
};

} // namespace Ms
