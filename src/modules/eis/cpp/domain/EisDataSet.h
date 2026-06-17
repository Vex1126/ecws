#pragma once

#include <QHash>
#include <QJsonObject>
#include <QString>
#include <QVariantMap>
#include <QVector>

namespace Ms {

/** In-memory spectrum; JSON layout compatible with deareis.data.DataSet. */
struct EisDataSet {
    QString uuid;
    QString label;
    QString path;
    QVector<double> frequencies;
    QVector<double> realImpedances;
    QVector<double> imagImpedances;
    /** index -> true means excluded (DearEIS mask semantics). */
    QHash<int, bool> mask;

    bool isValid() const { return !frequencies.isEmpty() && frequencies.size() == realImpedances.size()
                                  && frequencies.size() == imagImpedances.size(); }
    int pointCount(bool masked = false) const;
    QJsonObject toJson(bool session = true) const;
    static EisDataSet fromJson(const QJsonObject &obj, QString *errorOut = nullptr);
    static EisDataSet fromSpectrumArrays(const QVector<double> &f, const QVector<double> &re,
                                         const QVector<double> &im, const QString &label = {},
                                         const QString &path = {});
};

QVariantMap spectrumRowToVariantMap(int index, double freq, double re, double im, bool hidden);

} // namespace Ms
