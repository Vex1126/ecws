#include "TelemetryCatalog.h"

#include <QtCore/QFile>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QVariant>
#include <QtCore/QVariantMap>

namespace Ms {

bool TelemetryCatalog::loadMs(const QString &filePath)
{
    m_msRows.clear();
    return parseGroupsFile(filePath, &m_msRows, true);
}

bool TelemetryCatalog::loadLc(const QString &filePath)
{
    m_lcRows.clear();
    return parseGroupsFile(filePath, &m_lcRows, false);
}

bool TelemetryCatalog::skipMsFileConfigGroup(const QJsonObject &groupObj)
{
    const QString id = groupObj.value(QStringLiteral("id")).toString();
    if (id == QStringLiteral("ms_files"))
        return true;
    const QString title = groupObj.value(QStringLiteral("title")).toString();
    if (title.contains(QStringLiteral("质谱文件与配置")))
        return true;
    return false;
}

void TelemetryCatalog::appendGroupRows(const QJsonObject &g, QVector<Row> *out)
{
    const QString groupTitle = g.value(QStringLiteral("title")).toString();
    const QJsonArray params = g.value(QStringLiteral("parameters")).toArray();
    for (const QJsonValue &pv : params) {
        const QJsonObject p = pv.toObject();
        Row r;
        r.group = groupTitle;
        r.name = p.value(QStringLiteral("name")).toString();
        r.unit = p.value(QStringLiteral("unit")).toString();
        r.paramId = p.value(QStringLiteral("id")).toString();
        if (!r.paramId.isEmpty())
            out->append(r);
    }
}

bool TelemetryCatalog::parseGroupsFile(const QString &filePath, QVector<Row> *out, bool msDeviceFilter)
{
    QFile f(filePath);
    if (!f.open(QIODevice::ReadOnly))
        return false;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject())
        return false;
    const QJsonObject root = doc.object();
    const QJsonArray groups = root.value(QStringLiteral("groups")).toArray();
    for (const QJsonValue &gv : groups) {
        const QJsonObject g = gv.toObject();
        if (msDeviceFilter && skipMsFileConfigGroup(g))
            continue;
        appendGroupRows(g, out);
    }
    return true;
}

QString TelemetryCatalog::valueToDisplayString(const QJsonValue &v)
{
    if (v.isNull() || v.isUndefined())
        return QStringLiteral("—");
    if (v.isBool())
        return v.toBool() ? QStringLiteral("true") : QStringLiteral("false");
    if (v.isDouble())
        return QString::number(v.toDouble(), 'f', 4);
    if (v.isString())
        return v.toString();
    if (v.isArray())
        return QString::fromUtf8(QJsonDocument(v.toArray()).toJson(QJsonDocument::Compact));
    if (v.isObject())
        return QString::fromUtf8(QJsonDocument(v.toObject()).toJson(QJsonDocument::Compact));
    return v.toVariant().toString();
}

QVariantList TelemetryCatalog::msTableRows(const QJsonObject &values) const
{
    QVariantList out;
    out.reserve(m_msRows.size());
    for (const Row &r : m_msRows) {
        QVariantMap m;
        m.insert(QStringLiteral("group"), r.group);
        m.insert(QStringLiteral("name"), r.name);
        m.insert(QStringLiteral("unit"), r.unit);
        m.insert(QStringLiteral("value"), valueToDisplayString(values.value(r.paramId)));
        out.append(QVariant::fromValue(m));
    }
    return out;
}

QVariantList TelemetryCatalog::lcTableRows(const QJsonObject &values) const
{
    QVariantList out;
    out.reserve(m_lcRows.size());
    for (const Row &r : m_lcRows) {
        QVariantMap m;
        m.insert(QStringLiteral("group"), r.group);
        m.insert(QStringLiteral("name"), r.name);
        m.insert(QStringLiteral("unit"), r.unit);
        m.insert(QStringLiteral("value"), valueToDisplayString(values.value(r.paramId)));
        out.append(QVariant::fromValue(m));
    }
    return out;
}

} // namespace Ms
