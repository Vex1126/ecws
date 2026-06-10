#pragma once

#include <QtCore/QJsonValue>
#include <QtCore/QVariantMap>

namespace Ms {

class MethodJsonLogic
{
public:
    explicit MethodJsonLogic(const QVariantMap &variables);

    bool evaluateBoolean(const QJsonValue &logic, bool defaultValue = false);
    QVariant evaluate(const QJsonValue &logic);

private:
    QVariantMap m_vars;

    QVariant evalNode(const QJsonValue &node);
    bool toBool(const QVariant &value) const;
    double toNumber(const QVariant &value, bool *ok = nullptr) const;
    bool compareNumbers(const QVariant &lhs, const QVariant &rhs, const QString &op) const;
};

} // namespace Ms
