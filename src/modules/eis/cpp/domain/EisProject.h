#pragma once

#include "EisDataSet.h"

#include <QHash>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

namespace Ms {

/** Mirrors deareis.data.Project (session state). */
class EisProject
{
public:
    EisProject();

    QString uuid() const { return m_uuid; }
    QString label() const { return m_label; }
    QString path() const { return m_path; }
    void setLabel(const QString &label) { m_label = label; }
    void setPath(const QString &path) { m_path = path; }

    QVector<EisDataSet> dataSets() const { return m_dataSets; }
    EisDataSet *dataSetByUuid(const QString &uuid);
    const EisDataSet *dataSetByUuid(const QString &uuid) const;

    void addDataSet(const EisDataSet &ds);
    bool deleteDataSet(const QString &uuid);
    bool editDataSetLabel(const QString &uuid, const QString &label);
    bool editDataSetPath(const QString &uuid, const QString &path);
    bool setDataSetMask(const QString &uuid, const QHash<int, bool> &mask);
    bool toggleDataPoint(const QString &uuid, int index, bool hidden);

    QVariantList fitResults(const QString &dataUuid) const;
    void addFit(const QString &dataUuid, const QVariantMap &fit);
    bool deleteFit(const QString &dataUuid, const QString &fitUuid);

    QVariantList simulations() const { return m_simulations; }
    void addSimulation(const QVariantMap &simulation);
    bool deleteSimulation(const QString &simulationUuid);

    bool loadFromFile(const QString &path, QString *errorOut = nullptr);
    bool saveToFile(const QString &path, QString *errorOut = nullptr) const;
    void clear();

    QVariantMap toVariantMap() const;

private:
    QString m_uuid;
    QString m_label;
    QString m_path;
    QVector<EisDataSet> m_dataSets;
    QHash<QString, QVariantList> m_fits;
    QVariantList m_simulations;
};

} // namespace Ms
