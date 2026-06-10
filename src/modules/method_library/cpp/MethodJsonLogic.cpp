#include "MethodJsonLogic.h"

#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <cmath>

namespace Ms {

MethodJsonLogic::MethodJsonLogic(const QVariantMap &variables)
    : m_vars(variables)
{
}

bool MethodJsonLogic::evaluateBoolean(const QJsonValue &logic, const bool defaultValue)
{
    const auto result = evaluate(logic);
    if (!result.isValid())
        return defaultValue;
    return toBool(result);
}

QVariant MethodJsonLogic::evaluate(const QJsonValue &logic)
{
    return evalNode(logic);
}

QVariant MethodJsonLogic::evalNode(const QJsonValue &node)
{
    if (node.isBool())
        return node.toBool();
    if (node.isDouble())
        return node.toDouble();
    if (node.isString())
        return node.toString();
    if (!node.isObject())
        return {};

    const QJsonObject obj = node.toObject();
    if (obj.isEmpty())
        return {};

    const auto it = obj.begin();
    const QString op = it.key();
    const QJsonValue args = it.value();

    if (op == QStringLiteral("var")) {
        if (args.isString())
            return m_vars.value(args.toString());
        if (args.isObject()) {
            const auto name = args.toObject().value(QStringLiteral("var")).toString();
            const auto fallback = args.toObject().value(QStringLiteral("default"));
            if (m_vars.contains(name))
                return m_vars.value(name);
            if (!fallback.isUndefined())
                return evalNode(fallback);
            return {};
        }
        return {};
    }

    auto evalArgs = [this](const QJsonValue &value) -> QVariantList {
        QVariantList out;
        if (value.isArray()) {
            const auto arr = value.toArray();
            out.reserve(arr.size());
            for (const auto &entry : arr)
                out.push_back(evalNode(entry));
        } else {
            out.push_back(evalNode(value));
        }
        return out;
    };

    if (op == QStringLiteral("and")) {
        for (const auto &entry : evalArgs(args)) {
            if (!toBool(entry))
                return false;
        }
        return true;
    }

    if (op == QStringLiteral("or")) {
        for (const auto &entry : evalArgs(args)) {
            if (toBool(entry))
                return true;
        }
        return false;
    }

    if (op == QStringLiteral("if")) {
        const auto parts = evalArgs(args);
        if (parts.size() < 2)
            return {};
        if (toBool(parts.at(0)))
            return parts.at(1);
        if (parts.size() >= 3)
            return parts.at(2);
        return {};
    }

    if (op == QStringLiteral("!") || op == QStringLiteral("not")) {
        const auto parts = evalArgs(args);
        return parts.isEmpty() ? false : !toBool(parts.first());
    }

    if (op == QStringLiteral("==") || op == QStringLiteral("!=") || op == QStringLiteral(">")
        || op == QStringLiteral(">=") || op == QStringLiteral("<") || op == QStringLiteral("<=")) {
        const auto parts = evalArgs(args);
        if (parts.size() < 2)
            return false;
        if (op == QStringLiteral("==")) {
            if (parts.at(0).metaType().id() == QMetaType::QString
                || parts.at(1).metaType().id() == QMetaType::QString)
                return parts.at(0).toString() == parts.at(1).toString();
            bool okL = false;
            bool okR = false;
            const double l = toNumber(parts.at(0), &okL);
            const double r = toNumber(parts.at(1), &okR);
            if (okL && okR)
                return qFuzzyCompare(1.0 + l, 1.0 + r);
            return parts.at(0) == parts.at(1);
        }
        if (op == QStringLiteral("!=")) {
            if (parts.at(0).metaType().id() == QMetaType::QString
                || parts.at(1).metaType().id() == QMetaType::QString)
                return parts.at(0).toString() != parts.at(1).toString();
            bool okL = false;
            bool okR = false;
            const double l = toNumber(parts.at(0), &okL);
            const double r = toNumber(parts.at(1), &okR);
            if (okL && okR)
                return !qFuzzyCompare(1.0 + l, 1.0 + r);
            return parts.at(0) != parts.at(1);
        }
        return compareNumbers(parts.at(0), parts.at(1), op);
    }

    if (op == QStringLiteral("+") || op == QStringLiteral("-") || op == QStringLiteral("*")
        || op == QStringLiteral("/")) {
        const auto parts = evalArgs(args);
        if (parts.size() < 2)
            return {};
        bool okL = false;
        bool okR = false;
        const double l = toNumber(parts.at(0), &okL);
        const double r = toNumber(parts.at(1), &okR);
        if (!okL || !okR)
            return {};
        if (op == QStringLiteral("+"))
            return l + r;
        if (op == QStringLiteral("-"))
            return l - r;
        if (op == QStringLiteral("*"))
            return l * r;
        if (std::abs(r) < 1e-15)
            return {};
        return l / r;
    }

    if (op == QStringLiteral("abs")) {
        const auto parts = evalArgs(args);
        if (parts.isEmpty())
            return {};
        bool ok = false;
        const double v = toNumber(parts.first(), &ok);
        return ok ? std::abs(v) : QVariant{};
    }

    // UI side-effect operators — not evaluated as validation predicates.
    if (op == QStringLiteral("set_disable") || op == QStringLiteral("set_enable"))
        return true;

    return {};
}

bool MethodJsonLogic::toBool(const QVariant &value) const
{
    if (!value.isValid() || value.isNull())
        return false;
    if (value.metaType().id() == QMetaType::Bool)
        return value.toBool();
    if (value.canConvert(QMetaType(QMetaType::Double))) {
        bool ok = false;
        const double n = value.toDouble(&ok);
        return ok && std::abs(n) > 1e-15;
    }
    if (value.metaType().id() == QMetaType::QString) {
        const auto s = value.toString().trimmed().toLower();
        return s == QStringLiteral("1") || s == QStringLiteral("true") || s == QStringLiteral("yes")
               || s == QStringLiteral("on");
    }
    return false;
}

double MethodJsonLogic::toNumber(const QVariant &value, bool *ok) const
{
    if (value.metaType().id() == QMetaType::Bool) {
        if (ok)
            *ok = true;
        return value.toBool() ? 1.0 : 0.0;
    }
    bool localOk = false;
    const double n = value.toDouble(&localOk);
    if (ok)
        *ok = localOk;
    return n;
}

bool MethodJsonLogic::compareNumbers(const QVariant &lhs,
                                     const QVariant &rhs,
                                     const QString &op) const
{
    bool okL = false;
    bool okR = false;
    const double l = toNumber(lhs, &okL);
    const double r = toNumber(rhs, &okR);
    if (!okL || !okR)
        return false;
    if (op == QStringLiteral(">"))
        return l > r;
    if (op == QStringLiteral(">="))
        return l >= r;
    if (op == QStringLiteral("<"))
        return l < r;
    if (op == QStringLiteral("<="))
        return l <= r;
    return false;
}

} // namespace Ms
