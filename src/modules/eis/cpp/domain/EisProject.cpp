#include "EisProject.h"

#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QUuid>

namespace Ms {

EisProject::EisProject()
{
    m_uuid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    m_label = QStringLiteral("Project");
}

EisDataSet *EisProject::dataSetByUuid(const QString &uuid)
{
    for (EisDataSet &ds : m_dataSets) {
        if (ds.uuid == uuid)
            return &ds;
    }
    return nullptr;
}

const EisDataSet *EisProject::dataSetByUuid(const QString &uuid) const
{
    for (const EisDataSet &ds : m_dataSets) {
        if (ds.uuid == uuid)
            return &ds;
    }
    return nullptr;
}

void EisProject::addDataSet(const EisDataSet &ds)
{
    for (const EisDataSet &existing : m_dataSets) {
        if (existing.uuid == ds.uuid)
            return;
    }
    m_dataSets.append(ds);
}

bool EisProject::deleteDataSet(const QString &uuid)
{
    for (int i = 0; i < m_dataSets.size(); ++i) {
        if (m_dataSets[i].uuid == uuid) {
            m_dataSets.removeAt(i);
            m_fits.remove(uuid);
            return true;
        }
    }
    return false;
}

bool EisProject::editDataSetLabel(const QString &uuid, const QString &label)
{
    if (EisDataSet *ds = dataSetByUuid(uuid)) {
        ds->label = label;
        return true;
    }
    return false;
}

bool EisProject::editDataSetPath(const QString &uuid, const QString &path)
{
    if (EisDataSet *ds = dataSetByUuid(uuid)) {
        ds->path = path;
        return true;
    }
    return false;
}

bool EisProject::setDataSetMask(const QString &uuid, const QHash<int, bool> &mask)
{
    if (EisDataSet *ds = dataSetByUuid(uuid)) {
        ds->mask = mask;
        return true;
    }
    return false;
}

bool EisProject::toggleDataPoint(const QString &uuid, int index, bool hidden)
{
    if (EisDataSet *ds = dataSetByUuid(uuid)) {
        if (hidden)
            ds->mask.insert(index, true);
        else
            ds->mask.remove(index);
        return true;
    }
    return false;
}

QVariantList EisProject::fitResults(const QString &dataUuid) const
{
    return m_fits.value(dataUuid);
}

void EisProject::addFit(const QString &dataUuid, const QVariantMap &fit)
{
    QVariantList list = m_fits.value(dataUuid);
    list.append(fit);
    m_fits.insert(dataUuid, list);
}

bool EisProject::deleteFit(const QString &dataUuid, const QString &fitUuid)
{
    if (!m_fits.contains(dataUuid))
        return false;
    QVariantList list = m_fits.value(dataUuid);
    for (int i = 0; i < list.size(); ++i) {
        if (list[i].toMap().value(QStringLiteral("uuid")).toString() == fitUuid) {
            list.removeAt(i);
            m_fits.insert(dataUuid, list);
            return true;
        }
    }
    return false;
}

void EisProject::addSimulation(const QVariantMap &simulation)
{
    m_simulations.append(simulation);
}

bool EisProject::deleteSimulation(const QString &simulationUuid)
{
    for (int i = 0; i < m_simulations.size(); ++i) {
        if (m_simulations[i].toMap().value(QStringLiteral("uuid")).toString() == simulationUuid) {
            m_simulations.removeAt(i);
            return true;
        }
    }
    return false;
}

bool EisProject::loadFromFile(const QString &path, QString *errorOut)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        if (errorOut)
            *errorOut = QStringLiteral("Cannot open project: %1").arg(path);
        return false;
    }
    QJsonParseError err;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &err);
    file.close();
    if (err.error != QJsonParseError::NoError) {
        if (errorOut)
            *errorOut = err.errorString();
        return false;
    }

    const QJsonObject root = doc.object();
    const int projectVersion = root.value(QStringLiteral("version")).toInt(1);
    if (projectVersion > 7) {
        if (errorOut)
            *errorOut = QStringLiteral("Unsupported EIS project version: %1").arg(projectVersion);
        return false;
    }
    clear();
    m_path = path;
    m_uuid = root.value(QStringLiteral("uuid")).toString(m_uuid);
    m_label = root.value(QStringLiteral("label")).toString(m_label);

    const QJsonArray dataArr = root.value(QStringLiteral("data_sets")).toArray();
    for (const QJsonValue &v : dataArr) {
        EisDataSet ds = EisDataSet::fromJson(v.toObject(), errorOut);
        if (ds.isValid())
            m_dataSets.append(ds);
    }

    const QJsonObject fitsObj = root.value(QStringLiteral("fits")).toObject();
    for (auto it = fitsObj.constBegin(); it != fitsObj.constEnd(); ++it) {
        QVariantList fits;
        const QJsonArray arr = it.value().toArray();
        for (const QJsonValue &fv : arr) {
            QVariantMap fit = fv.toObject().toVariantMap();
            if (!fit.contains(QStringLiteral("version")))
                fit.insert(QStringLiteral("version"), 0);
            fits.append(fit);
        }
        m_fits.insert(it.key(), fits);
    }

    const QJsonArray simArr = root.value(QStringLiteral("simulations")).toArray();
    for (const QJsonValue &v : simArr) {
        QVariantMap simulation = v.toObject().toVariantMap();
        if (!simulation.contains(QStringLiteral("version")))
            simulation.insert(QStringLiteral("version"), 0);
        m_simulations.append(simulation);
    }

    return true;
}

bool EisProject::saveToFile(const QString &path, QString *errorOut) const
{
    QJsonObject root;
    root.insert(QStringLiteral("version"), 7);
    root.insert(QStringLiteral("uuid"), m_uuid);
    root.insert(QStringLiteral("label"), m_label);
    root.insert(QStringLiteral("notes"), QString());

    QJsonArray dataArr;
    for (const EisDataSet &ds : m_dataSets)
        dataArr.append(ds.toJson(false));
    root.insert(QStringLiteral("data_sets"), dataArr);

    QJsonObject fitsObj;
    for (auto it = m_fits.constBegin(); it != m_fits.constEnd(); ++it) {
        QJsonArray arr;
        for (const QVariant &v : it.value()) {
            const QJsonObject o = QJsonObject::fromVariantMap(v.toMap());
            arr.append(o);
        }
        fitsObj.insert(it.key(), arr);
    }
    root.insert(QStringLiteral("fits"), fitsObj);

    QJsonArray simArr;
    for (const QVariant &v : m_simulations) {
        const QJsonObject o = QJsonObject::fromVariantMap(v.toMap());
        simArr.append(o);
    }
    root.insert(QStringLiteral("simulations"), simArr);
    root.insert(QStringLiteral("tests"), QJsonObject());
    root.insert(QStringLiteral("drts"), QJsonObject());
    root.insert(QStringLiteral("zhits"), QJsonObject());
    root.insert(QStringLiteral("plots"), QJsonArray());

    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        if (errorOut)
            *errorOut = QStringLiteral("Cannot write project: %1").arg(path);
        return false;
    }
    file.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    file.close();
    return true;
}

void EisProject::clear()
{
    m_dataSets.clear();
    m_fits.clear();
    m_simulations.clear();
}

QVariantMap EisProject::toVariantMap() const
{
    QVariantMap m;
    m.insert(QStringLiteral("uuid"), m_uuid);
    m.insert(QStringLiteral("label"), m_label);
    m.insert(QStringLiteral("path"), m_path);
    return m;
}

} // namespace Ms
