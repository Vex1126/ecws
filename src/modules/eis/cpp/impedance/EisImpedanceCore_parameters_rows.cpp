#include "EisImpedanceCoreInternal.h"

namespace Ms {

namespace EisImpDetail {

void applyParameterOverrides(QVector<ElementInstance> *instances, const QVariantList &parameters)
{
    QHash<QString, QHash<QString, double>> lookup;
    for (const QVariant &v : parameters) {
        const QVariantMap m = v.toMap();
        const QString ename = m.value(QStringLiteral("element")).toString();
        const QString key = m.value(QStringLiteral("key")).toString();
        lookup[ename].insert(key, m.value(QStringLiteral("value")).toDouble());
    }
    for (ElementInstance &inst : *instances) {
        const auto it = lookup.find(inst.name);
        if (it == lookup.end())
            continue;
        for (auto kv = it->cbegin(); kv != it->cend(); ++kv)
            inst.values[kv.key()] = kv.value();
    }
}

QString buildExtendedCdcFromAst(const EisCdcAst &root, const QVector<ElementInstance> &instances)
{
    int idx = 0;
    QString body = serializeAstWithExtended(root, instances, &idx);
    if (!body.startsWith(QLatin1Char('[')))
        body = QLatin1Char('[') + body + QLatin1Char(']');
    return body;
}


} // namespace EisImpDetail

} // namespace Ms
