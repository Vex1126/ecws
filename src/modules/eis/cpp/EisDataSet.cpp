#include "EisDataSet.h"

#include <QJsonArray>
#include <QtCore/qmath.h>
#include <QUuid>

namespace Ms {

int EisDataSet::pointCount(bool masked) const
{
    if (!masked)
        return frequencies.size();
    int n = 0;
    for (int i = 0; i < frequencies.size(); ++i) {
        if (!mask.value(i, false))
            ++n;
    }
    return n;
}

QJsonObject EisDataSet::toJson(bool session) const
{
    QJsonObject obj;
    obj.insert(QStringLiteral("version"), 2);
    obj.insert(QStringLiteral("uuid"), uuid);
    obj.insert(QStringLiteral("label"), label);
    obj.insert(QStringLiteral("path"), path);
    QJsonArray fArr;
    QJsonArray reArr;
    QJsonArray imArr;
    for (int i = 0; i < frequencies.size(); ++i) {
        fArr.append(frequencies[i]);
        reArr.append(realImpedances[i]);
        imArr.append(imagImpedances[i]);
    }
    obj.insert(QStringLiteral("frequencies"), fArr);
    obj.insert(QStringLiteral("real_impedances"), reArr);
    obj.insert(QStringLiteral("imaginary_impedances"), imArr);
    QJsonObject maskObj;
    for (auto it = mask.constBegin(); it != mask.constEnd(); ++it) {
        if (!session && !it.value())
            continue;
        maskObj.insert(QString::number(it.key()), it.value());
    }
    obj.insert(QStringLiteral("mask"), maskObj);
    return obj;
}

EisDataSet EisDataSet::fromJson(const QJsonObject &obj, QString *errorOut)
{
    EisDataSet ds;
    ds.uuid = obj.value(QStringLiteral("uuid")).toString();
    if (ds.uuid.isEmpty())
        ds.uuid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    ds.label = obj.value(QStringLiteral("label")).toString();
    ds.path = obj.value(QStringLiteral("path")).toString();

    const auto readArray = [&](const char *key, QVector<double> *out) -> bool {
        const QJsonValue v = obj.value(QLatin1String(key));
        if (!v.isArray()) {
            if (errorOut)
                *errorOut = QStringLiteral("Missing array: %1").arg(QLatin1String(key));
            return false;
        }
        const QJsonArray arr = v.toArray();
        out->reserve(arr.size());
        for (const QJsonValue &item : arr)
            out->append(item.toDouble());
        return true;
    };

    if (!readArray("frequencies", &ds.frequencies)
        || !readArray("real_impedances", &ds.realImpedances)
        || !readArray("imaginary_impedances", &ds.imagImpedances)) {
        return ds;
    }

    const QJsonObject maskObj = obj.value(QStringLiteral("mask")).toObject();
    for (auto it = maskObj.constBegin(); it != maskObj.constEnd(); ++it) {
        bool ok = false;
        const int idx = it.key().toInt(&ok);
        if (ok)
            ds.mask.insert(idx, it.value().toBool());
    }
    return ds;
}

EisDataSet EisDataSet::fromSpectrumArrays(const QVector<double> &f, const QVector<double> &re,
                                          const QVector<double> &im, const QString &label,
                                          const QString &path)
{
    EisDataSet ds;
    ds.uuid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    ds.label = label.isEmpty() ? QStringLiteral("Data set") : label;
    ds.path = path;
    ds.frequencies = f;
    ds.realImpedances = re;
    ds.imagImpedances = im;
    return ds;
}

QVariantMap spectrumRowToVariantMap(int index, double freq, double re, double im, bool hidden)
{
    const double mod = std::sqrt(re * re + im * im);
    const double phaseDeg = std::atan2(im, re) * 180.0 / M_PI;
    QVariantMap row;
    row.insert(QStringLiteral("hidden"), hidden);
    row.insert(QStringLiteral("index"), index + 1);
    row.insert(QStringLiteral("freq"), freq);
    row.insert(QStringLiteral("re"), re);
    row.insert(QStringLiteral("negIm"), -im);
    row.insert(QStringLiteral("mod"), mod);
    row.insert(QStringLiteral("negPhase"), -phaseDeg);
    return row;
}

} // namespace Ms
