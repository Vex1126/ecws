#include "DataProcessingService.h"

#include <algorithm>
#include <cmath>
#include <QVector>

namespace Ms {
namespace {

QVector<double> smooth(const QVector<double> &ys, int window)
{
    QVector<double> out;
    const int half = std::max(1, window / 2);
    out.reserve(ys.size());
    for (int i = 0; i < ys.size(); ++i) {
        double sum = 0;
        int count = 0;
        for (int j = i - half; j <= i + half; ++j) {
            if (j >= 0 && j < ys.size()) {
                sum += ys.at(j);
                ++count;
            }
        }
        out.append(sum / std::max(1, count));
    }
    return out;
}

QVector<double> derivative(const QVector<double> &xs, const QVector<double> &ys)
{
    QVector<double> out;
    out.reserve(ys.size());
    for (int i = 0; i < ys.size(); ++i) {
        const int lo = std::max(0, i - 1);
        const int hi = std::min(static_cast<int>(ys.size()) - 1, i + 1);
        const double dx = xs.at(hi) - xs.at(lo);
        out.append((ys.at(hi) - ys.at(lo)) / (std::abs(dx) < 1e-12 ? 1.0 : dx));
    }
    return out;
}

QVector<double> integral(const QVector<double> &xs, const QVector<double> &ys)
{
    QVector<double> out;
    out.reserve(ys.size());
    double acc = 0;
    out.append(0);
    for (int i = 1; i < ys.size(); ++i) {
        acc += ((ys.at(i) + ys.at(i - 1)) / 2.0) * (xs.at(i) - xs.at(i - 1));
        out.append(acc);
    }
    return out;
}

QVector<double> baseline(const QVector<double> &ys)
{
    QVector<double> out;
    out.reserve(ys.size());
    const double a = ys.isEmpty() ? 0 : ys.first();
    const double b = ys.isEmpty() ? 0 : ys.last();
    for (int i = 0; i < ys.size(); ++i)
        out.append(ys.at(i) - (a + (b - a) * (i / static_cast<double>(std::max(1, static_cast<int>(ys.size()) - 1)))));
    return out;
}

QVector<double> scale(const QVector<double> &ys, double factor)
{
    QVector<double> out;
    out.reserve(ys.size());
    for (double y : ys)
        out.append(y * factor);
    return out;
}

QVariantMap point(double x, double y)
{
    return {{QStringLiteral("x"), x}, {QStringLiteral("y"), y}};
}

} // namespace

QVariantList DataProcessingService::applyProcessing(const QVariantList &points,
                                                    const QVariantList &chain) const
{
    QVector<double> xs;
    QVector<double> ys;
    xs.reserve(points.size());
    ys.reserve(points.size());
    for (const QVariant &value : points) {
        const QVariantMap p = value.toMap();
        xs.append(p.value(QStringLiteral("x")).toDouble());
        ys.append(p.value(QStringLiteral("y")).toDouble());
    }
    for (const QVariant &value : chain) {
        const QVariantMap step = value.toMap();
        const QString type = step.value(QStringLiteral("type")).toString();
        if (type == QLatin1String("smooth"))
            ys = smooth(ys, step.value(QStringLiteral("window"), 5).toInt());
        else if (type == QLatin1String("derivative"))
            ys = derivative(xs, ys);
        else if (type == QLatin1String("integral"))
            ys = integral(xs, ys);
        else if (type == QLatin1String("baseline"))
            ys = baseline(ys);
        else if (type == QLatin1String("semi")) {
            const bool useDerivative =
                step.value(QStringLiteral("mode")).toString() == QLatin1String("derivative");
            ys = scale(useDerivative ? derivative(xs, ys) : integral(xs, ys), 0.5);
        }
    }
    QVariantList out;
    for (int i = 0; i < xs.size(); ++i)
        out.append(point(xs.at(i), std::round(ys.at(i) * 10000.0) / 10000.0));
    return out;
}

QVariantList DataProcessingService::detectPeaks(const QVariantList &points, double minX, double maxX) const
{
    QVariantMap maxPoint;
    QVariantMap minPoint;
    bool hasValue = false;
    for (const QVariant &value : points) {
        QVariantMap p = value.toMap();
        const double x = p.value(QStringLiteral("x")).toDouble();
        const double y = p.value(QStringLiteral("y")).toDouble();
        if (x < minX || x > maxX)
            continue;
        if (!hasValue || y > maxPoint.value(QStringLiteral("y")).toDouble())
            maxPoint = p;
        if (!hasValue || y < minPoint.value(QStringLiteral("y")).toDouble())
            minPoint = p;
        hasValue = true;
    }
    QVariantList out;
    if (!hasValue)
        return out;
    maxPoint.insert(QStringLiteral("kind"), QStringLiteral("max"));
    out.append(maxPoint);
    if (std::abs(maxPoint.value(QStringLiteral("y")).toDouble()
                 - minPoint.value(QStringLiteral("y")).toDouble())
        > 1e-6) {
        minPoint.insert(QStringLiteral("kind"), QStringLiteral("min"));
        out.append(minPoint);
    }
    return out;
}

} // namespace Ms
