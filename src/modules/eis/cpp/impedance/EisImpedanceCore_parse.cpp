#include "EisImpedanceCoreInternal.h"

namespace Ms {

namespace EisImpDetail {

QHash<QString, double> parseExtendedBlock(const QString &suffix)
{
    QHash<QString, double> out;
    QString block = suffix.trimmed();
    if (block.startsWith(QLatin1Char('{')) && block.endsWith(QLatin1Char('}')))
        block = block.mid(1, block.size() - 2);
    const QStringList parts = block.split(QLatin1Char(','), Qt::SkipEmptyParts);
    for (QString part : parts) {
        part = part.trimmed();
        const int eq = part.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;
        const QString key = part.left(eq).trimmed();
        QString val = part.mid(eq + 1).trimmed();
        const int colon = val.indexOf(QLatin1Char(':'));
        if (colon > 0)
            val = val.left(colon).trimmed();
        bool ok = false;
        double d = 0.0;
        if (val.compare(QStringLiteral("inf"), Qt::CaseInsensitive) == 0
            || val.startsWith(QLatin1String("inf"), Qt::CaseInsensitive)) {
            d = kInf;
            ok = true;
        } else {
            d = val.toDouble(&ok);
        }
        if (ok && !key.isEmpty())
            out.insert(key, d);
    }
    return out;
}

QStringList splitExtendedPairs(const QString &block)
{
    QStringList out;
    QString cur;
    int square = 0;
    int round = 0;
    for (const QChar c : block) {
        if (c == QLatin1Char('['))
            ++square;
        else if (c == QLatin1Char(']'))
            --square;
        else if (c == QLatin1Char('('))
            ++round;
        else if (c == QLatin1Char(')'))
            --round;
        else if (c == QLatin1Char(',') && square == 0 && round == 0) {
            const QString trimmed = cur.trimmed();
            if (!trimmed.isEmpty())
                out.append(trimmed);
            cur.clear();
            continue;
        }
        cur += c;
    }
    const QString trimmed = cur.trimmed();
    if (!trimmed.isEmpty())
        out.append(trimmed);
    return out;
}

bool parseExtendedScalarValue(const QString &val, double *out)
{
    QString v = val.trimmed();
    if (v.compare(QStringLiteral("inf"), Qt::CaseInsensitive) == 0
        || v.startsWith(QLatin1String("inf"), Qt::CaseInsensitive)) {
        *out = kInf;
        return true;
    }
    bool ok = false;
    *out = v.toDouble(&ok);
    return ok;
}

void parseOneExtendedPair(const QString &key, const QString &rawVal, ElementInstance *inst)
{
    if (!inst || key.isEmpty())
        return;
    QString v = rawVal.trimmed();
    bool fixed = false;
    if (v.endsWith(QLatin1Char('F'), Qt::CaseInsensitive)) {
        fixed = true;
        v.chop(1);
        v = v.trimmed();
    }
    ParamLimitMeta meta;
    meta.fixed = fixed;
    const int colon = v.indexOf(QLatin1Char(':'));
    if (colon >= 0) {
        meta.label = v.mid(colon + 1).trimmed();
        v = v.left(colon).trimmed();
    }
    if (v.isEmpty()) {
        if (!meta.label.isEmpty())
            inst->paramMeta.insert(key, meta);
        return;
    }

    const QStringList segs = v.split(QLatin1Char('/'), Qt::KeepEmptyParts);
    auto parseLimitToken = [](const QString &token, double *out, bool *enabled) {
        if (token.isEmpty()) {
            *enabled = false;
            return;
        }
        if (token.compare(QStringLiteral("inf"), Qt::CaseInsensitive) == 0
            || token.startsWith(QLatin1String("inf"), Qt::CaseInsensitive)) {
            *enabled = false;
            return;
        }
        *enabled = parseExtendedScalarValue(token, out);
    };

    if (!segs.isEmpty() && !segs.front().isEmpty()) {
        double scalar = 0.0;
        if (parseExtendedScalarValue(segs.front(), &scalar))
            inst->values.insert(key, scalar);
    }
    if (segs.size() > 1)
        parseLimitToken(segs.at(1), &meta.lower, &meta.lowerEnabled);
    if (segs.size() > 2)
        parseLimitToken(segs.at(2), &meta.upper, &meta.upperEnabled);
    inst->paramMeta.insert(key, meta);
}

void parseExtendedSuffixIntoInstance(const QString &suffix, ElementInstance *inst)
{
    if (!inst)
        return;
    inst->values = parseExtendedBlock(suffix);
    QString block = suffix.trimmed();
    if (block.startsWith(QLatin1Char('{')) && block.endsWith(QLatin1Char('}')))
        block = block.mid(1, block.size() - 2);
    for (const QString &part : splitExtendedPairs(block)) {
        const int eq = part.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;
        parseOneExtendedPair(part.left(eq).trimmed(), part.mid(eq + 1).trimmed(), inst);
    }
}

void parseTlmExtendedBlock(const QString &suffix, QHash<QString, double> *values,
                           QHash<QString, QString> *subCircuits)
{
    QString block = suffix.trimmed();
    if (block.startsWith(QLatin1Char('{')) && block.endsWith(QLatin1Char('}')))
        block = block.mid(1, block.size() - 2);
    for (const QString &part : splitExtendedPairs(block)) {
        const int eq = part.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;
        const QString key = part.left(eq).trimmed();
        const QString val = part.mid(eq + 1).trimmed();
        if (val.isEmpty())
            continue;
        double scalar = 0.0;
        if (parseExtendedScalarValue(val, &scalar)) {
            values->insert(key, scalar);
        } else {
            subCircuits->insert(key, val);
        }
    }
}

void applyDefaultTlmSubCircuits(QHash<QString, QString> *subCircuits)
{
    if (!subCircuits->contains(QStringLiteral("X_1")))
        subCircuits->insert(QStringLiteral("X_1"), QStringLiteral("[R]"));
    if (!subCircuits->contains(QStringLiteral("Zeta")))
        subCircuits->insert(QStringLiteral("Zeta"),
                            QStringLiteral("[Q{Y=0.005,n=0.8}]"));
}

QString wrapSubcircuitCdc(QString cdc)
{
    cdc = cdc.trimmed();
    if (cdc.isEmpty())
        return {};
    if (cdc.startsWith(QLatin1Char('[')) || cdc.startsWith(QLatin1Char('(')))
        return cdc;
    return QLatin1Char('[') + cdc + QLatin1Char(']');
}

bool isTlmBoundaryShort(const QString &spec)
{
    const QString t = spec.trimmed().toLower();
    return t == QLatin1String("short") || t == QLatin1String("zero") || t == QLatin1String("0")
           || t == QLatin1String("[]");
}

bool isTlmBoundaryOpen(const QString &spec)
{
    const QString t = spec.trimmed().toLower();
    return spec.isEmpty() || t == QLatin1String("open") || t == QLatin1String("inf")
           || t == QLatin1String("none");
}

bool tlmSubcircuitLooksLikeCpe(const QString &spec)
{
    const QString s = spec.trimmed();
    return s.contains(QLatin1String("Q"), Qt::CaseInsensitive)
           || s.contains(QLatin1String("Zarc"), Qt::CaseInsensitive);
}

QHash<QString, double> paramsFromSingleElementSubcircuit(const QString &cdc, QString *elementOut)
{
    QHash<QString, double> out;
    if (elementOut)
        elementOut->clear();
    const QString wrapped = wrapSubcircuitCdc(cdc);
    if (wrapped.isEmpty())
        return out;
    QString err;
    EisCdcAst ast = parseCdcAstTree(wrapped, &err);
    if (!err.isEmpty())
        return out;
    if (ast.kind == EisCdcAstKind::Series && ast.children.size() == 1)
        ast = ast.children.front();
    if (ast.kind != EisCdcAstKind::Element)
        return out;
    if (elementOut)
        *elementOut = ast.element;
    out = parseExtendedBlock(ast.extendedSuffix);
    applyDefaultsForSymbol(ast.element, &out);
    return out;
}


} // namespace EisImpDetail

} // namespace Ms
