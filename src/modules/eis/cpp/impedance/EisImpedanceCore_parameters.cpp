#include "EisImpedanceCoreInternal.h"

namespace Ms {

namespace EisImpDetail {

QString formatExtendedBlock(const QHash<QString, double> &values)
{
    if (values.isEmpty())
        return QString();
    QStringList parts;
    for (auto it = values.cbegin(); it != values.cend(); ++it)
        parts.append(it.key() + QLatin1Char('=') + QString::number(it.value(), 'g', 6));
    return QLatin1Char('{') + parts.join(QLatin1Char(',')) + QLatin1Char('}');
}

QString serializeAstWithExtended(const EisCdcAst &node, const QVector<ElementInstance> &instances,
                                 int *index)
{
    if (node.kind == EisCdcAstKind::Element) {
        if (*index >= instances.size())
            return node.element;
        const ElementInstance &inst = instances.at((*index)++);
        return inst.symbol + formatExtendedBlock(inst.values);
    }
    if (node.kind == EisCdcAstKind::Series) {
        QString body;
        for (const EisCdcAst &child : node.children)
            body += serializeAstWithExtended(child, instances, index);
        return QLatin1Char('[') + body + QLatin1Char(']');
    }
    QString body;
    for (const EisCdcAst &child : node.children)
        body += serializeAstWithExtended(child, instances, index);
    return QLatin1Char('(') + body + QLatin1Char(')');
}

QVariantMap parameterRow(const ElementInstance &inst, const QString &key, const QString &unit,
                         const QString &desc, double value, double lower, double upper,
                         bool lowerEn, bool upperEn)
{
    QVariantMap row;
    row.insert(QStringLiteral("id"), inst.name + QLatin1Char('-') + key);
    row.insert(QStringLiteral("element"), inst.name);
    row.insert(QStringLiteral("key"), key);
    row.insert(QStringLiteral("label"), inst.name + QStringLiteral(" - ") + key);
    row.insert(QStringLiteral("description"), desc);
    row.insert(QStringLiteral("unit"), unit);
    row.insert(QStringLiteral("value"), value);
    row.insert(QStringLiteral("default_value"), value);
    row.insert(QStringLiteral("fixed"), false);
    row.insert(QStringLiteral("default_fixed"), false);
    row.insert(QStringLiteral("lower_limit"), lower);
    row.insert(QStringLiteral("upper_limit"), upper);
    row.insert(QStringLiteral("default_lower_limit"), lower);
    row.insert(QStringLiteral("default_upper_limit"), upper);
    row.insert(QStringLiteral("lower_enabled"), lowerEn);
    row.insert(QStringLiteral("upper_enabled"), upperEn);
    row.insert(QStringLiteral("default_lower_enabled"), lowerEn);
    row.insert(QStringLiteral("default_upper_enabled"), upperEn);
    return row;
}

QVariantMap buildParameterRow(const ElementInstance &inst, const QString &key, const QString &unit,
                              const QString &desc, double defaultValue, bool defaultLowerEn = true,
                              bool defaultUpperEn = false)
{
    const double value = inst.values.value(key, defaultValue);
    const ParamLimitMeta meta = inst.paramMeta.value(key);
    const bool lowerEn = inst.paramMeta.contains(key) ? meta.lowerEnabled : defaultLowerEn;
    const bool upperEn = inst.paramMeta.contains(key) ? meta.upperEnabled : defaultUpperEn;
    const double lower = meta.lowerEnabled ? meta.lower : 0.0;
    const double upper = meta.upperEnabled ? meta.upper : kInf;
    QVariantMap row =
        parameterRow(inst, key, unit, desc, value, lower, upper, lowerEn, upperEn);
    if (meta.fixed)
        row.insert(QStringLiteral("fixed"), true);
    return row;
}

void appendTlmParameterRows(const ElementInstance &inst, const QString &sym, QVariantList *out)
{
    const double ri = inst.values.value(QStringLiteral("R_i"), 1.0);
    const double y = inst.values.value(QStringLiteral("Y"), 0.005);
    const double n = inst.values.value(QStringLiteral("n"), 0.8);
    const double len = inst.values.value(QStringLiteral("L"), 1.0);
    out->append(parameterRow(inst, QStringLiteral("R_i"), QStringLiteral("Ω/m"),
                             QStringLiteral("Ionic resistance"), ri, 0.0, kInf, true, false));
    out->append(parameterRow(inst, QStringLiteral("Y"), QStringLiteral("S·s^n/m"),
                             QStringLiteral("Interfacial admittance"), y, 0.0, kInf, true, false));
    out->append(parameterRow(inst, QStringLiteral("n"), QString(),
                             QStringLiteral("CPE exponent (interface)"), n, 0.0, 1.0, true, true));
    out->append(parameterRow(inst, QStringLiteral("L"), QStringLiteral("m"),
                             QStringLiteral("Pore length"), len, 0.0, kInf, true, false));

    if (sym == QLatin1String("Tlmbq") || sym == QLatin1String("Tlmnq")) {
        const double yB = inst.values.value(QStringLiteral("Y_B"), 0.01);
        const double nB = inst.values.value(QStringLiteral("n_B"), 0.7);
        out->append(parameterRow(inst, QStringLiteral("Y_B"), QStringLiteral("S·s^n/m"),
                                 QStringLiteral("Inner boundary admittance"), yB, 0.0, kInf, true,
                                 false));
        out->append(parameterRow(inst, QStringLiteral("n_B"), QString(),
                                 QStringLiteral("CPE exponent (inner boundary)"), nB, 0.0, 1.0,
                                 true, true));
    }
    if (sym == QLatin1String("Tlmno") || sym == QLatin1String("Tlmnq")
        || sym == QLatin1String("Tlmns")) {
        const double rct = inst.values.value(QStringLiteral("R_ct"), 3.0);
        out->append(parameterRow(inst, QStringLiteral("R_ct"), QStringLiteral("Ω·m"),
                                 QStringLiteral("Charge transfer resistance"), rct, 0.0, kInf, true,
                                 false));
    }
    if (sym == QLatin1String("Tlmnq")) {
        const double rB = inst.values.value(QStringLiteral("R_B"), 5.0);
        out->append(parameterRow(inst, QStringLiteral("R_B"), QStringLiteral("Ω·m"),
                                 QStringLiteral("Inner boundary resistance"), rB, 0.0, kInf, true,
                                 false));
    }
}

QVariantList parametersFromInstances(const QVector<ElementInstance> &instances)
{
    QVariantList out;
    for (const ElementInstance &inst : instances) {
        const QString sym = inst.symbol;
        if (sym == QLatin1String("R")) {
            out.append(buildParameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                         QStringLiteral("Resistance"), 1000.0));
        } else if (sym == QLatin1String("RQ")) {
            const double r = inst.values.value(QStringLiteral("R"), 1000.0);
            const double t = inst.values.value(QStringLiteral("T"), 1e-3);
            const double n = inst.values.value(QStringLiteral("n"), 0.8);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Resistance (R||Q)"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("T"), QStringLiteral("s"),
                                  QStringLiteral("CPE time constant"), t, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("CPE exponent"), n, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("RL")) {
            const double r = inst.values.value(QStringLiteral("R"), 1000.0);
            const double l = inst.values.value(QStringLiteral("L"), 1.0);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Resistance (R||L)"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("L"), QStringLiteral("H"),
                                  QStringLiteral("Inductance (R||L)"), l, 0.0, kInf, true,
                                  false));
        } else if (sym == QLatin1String("RW")) {
            const double r = inst.values.value(QStringLiteral("R"), 1000.0);
            const double y = inst.values.value(QStringLiteral("Y"), 1e-3);
            const double n = inst.values.value(QStringLiteral("n"), 0.5);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Resistance (R+W)"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("Y"), QStringLiteral("S·s^n"),
                                  QStringLiteral("Warburg admittance (R+W)"), y, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("Warburg exponent (R+W)"), n, 0.0, 1.0, true,
                                  true));
        } else if (sym == QLatin1String("RC")) {
            const double r = inst.values.value(QStringLiteral("R"), 1000.0);
            const double c = inst.values.value(QStringLiteral("C"), 1e-6);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Resistance (R+C)"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("C"), QStringLiteral("F"),
                                  QStringLiteral("Capacitance (R+C)"), c, 1e-24, 1000.0, true,
                                  true));
        } else if (sym == QLatin1String("C")) {
            const double c = inst.values.value(QStringLiteral("C"), 1e-6);
            out.append(parameterRow(inst, QStringLiteral("C"), QStringLiteral("F"),
                                  QStringLiteral("Capacitance"), c, 1e-24, 1000.0, true, true));
        } else if (sym == QLatin1String("L")) {
            const double l = inst.values.value(QStringLiteral("L"), 1e-6);
            out.append(parameterRow(inst, QStringLiteral("L"), QStringLiteral("H"),
                                  QStringLiteral("Inductance"), l, 0.0, 1000.0, true, true));
        } else if (sym == QLatin1String("G")) {
            const double y = inst.values.value(QStringLiteral("Y"), 1.0);
            const double k = inst.values.value(QStringLiteral("k"), 1.0);
            const double n = inst.values.value(QStringLiteral("n"), 0.5);
            out.append(parameterRow(inst, QStringLiteral("Y"), QStringLiteral("S·s^n"),
                                  QStringLiteral("Gerischer admittance"), y, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("k"), QStringLiteral("s^-1"),
                                  QStringLiteral("Gerischer rate constant"), k, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("Gerischer exponent"), n, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("Ga")) {
            const double r = inst.values.value(QStringLiteral("R"), 1.0);
            const double tau = inst.values.value(QStringLiteral("tau"), 1.0);
            const double n = inst.values.value(QStringLiteral("n"), 0.5);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Gerischer resistance"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("tau"), QStringLiteral("s"),
                                  QStringLiteral("Gerischer time constant"), tau, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("Gerischer exponent"), n, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("H")) {
            const double dC = inst.values.value(QStringLiteral("dC"), 1e-6);
            const double tau = inst.values.value(QStringLiteral("tau"), 1.0);
            const double a = inst.values.value(QStringLiteral("a"), 0.9);
            const double b = inst.values.value(QStringLiteral("b"), 0.9);
            out.append(parameterRow(inst, QStringLiteral("dC"), QStringLiteral("F"),
                                  QStringLiteral("HN capacitance density"), dC, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("tau"), QStringLiteral("s"),
                                  QStringLiteral("HN relaxation time"), tau, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("a"), QString(),
                                  QStringLiteral("HN alpha"), a, 0.0, 1.0, true, true));
            out.append(parameterRow(inst, QStringLiteral("b"), QString(),
                                  QStringLiteral("HN beta"), b, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("Ha")) {
            const double r = inst.values.value(QStringLiteral("R"), 1.0);
            const double tau = inst.values.value(QStringLiteral("tau"), 1.0);
            const double a = inst.values.value(QStringLiteral("a"), 0.7);
            const double b = inst.values.value(QStringLiteral("b"), 0.8);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("HN resistance"), r, 0.0, kInf, true, false));
            out.append(parameterRow(inst, QStringLiteral("tau"), QStringLiteral("s"),
                                  QStringLiteral("HN relaxation time"), tau, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("a"), QString(),
                                  QStringLiteral("HN alpha"), a, 0.0, 1.0, true, true));
            out.append(parameterRow(inst, QStringLiteral("b"), QString(),
                                  QStringLiteral("HN beta"), b, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("La")) {
            const double l = inst.values.value(QStringLiteral("L"), 1e-6);
            const double n = inst.values.value(QStringLiteral("n"), 0.95);
            out.append(parameterRow(inst, QStringLiteral("L"), QStringLiteral("H"),
                                  QStringLiteral("Modified inductance"), l, 0.0, 1000.0, true,
                                  true));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("Modified inductor exponent"), n, 0.0, 1.0, true,
                                  true));
        } else if (sym == QLatin1String("Ls")) {
            const double ri = inst.values.value(QStringLiteral("R_i"), 10.0);
            const double rr = inst.values.value(QStringLiteral("R_r"), 1.0);
            const double y = inst.values.value(QStringLiteral("Y"), 0.01);
            const double n = inst.values.value(QStringLiteral("n"), 0.8);
            const double d = inst.values.value(QStringLiteral("d"), 0.2);
            out.append(parameterRow(inst, QStringLiteral("R_i"), QStringLiteral("Ω"),
                                  QStringLiteral("de Levie internal resistance"), ri, 0.0, kInf,
                                  true, false));
            out.append(parameterRow(inst, QStringLiteral("R_r"), QStringLiteral("Ω"),
                                  QStringLiteral("de Levie radial resistance"), rr, 0.0, kInf,
                                  true, false));
            out.append(parameterRow(inst, QStringLiteral("Y"), QStringLiteral("S·s^n"),
                                  QStringLiteral("de Levie admittance"), y, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("de Levie exponent"), n, 0.0, 1.0, true, true));
            out.append(parameterRow(inst, QStringLiteral("d"), QString(),
                                  QStringLiteral("de Levie thickness"), d, 0.0, kInf, true,
                                  false));
        } else if (sym == QLatin1String("Q") && inst.values.contains(QStringLiteral("Y"))) {
            QVariantMap yRow = buildParameterRow(inst, QStringLiteral("Y"),
                                                 QStringLiteral("S*s^n"),
                                                 QStringLiteral("CPE admittance"), 1e-6, true,
                                                 true);
            if (!inst.paramMeta.contains(QStringLiteral("Y"))) {
                yRow.insert(QStringLiteral("lower_limit"), 1e-24);
                yRow.insert(QStringLiteral("upper_limit"), 1e6);
            }
            out.append(yRow);
            out.append(buildParameterRow(inst, QStringLiteral("n"), QString(),
                                         QStringLiteral("CPE exponent"), 0.95, true, true));
        } else if (sym == QLatin1String("Q")) {
            if (inst.values.contains(QStringLiteral("Y"))) {
                out.append(buildParameterRow(inst, QStringLiteral("Y"), QStringLiteral("S·s^n"),
                                             QStringLiteral("CPE admittance"), 1e-5));
            } else {
                out.append(buildParameterRow(inst, QStringLiteral("T"), QStringLiteral("s"),
                                             QStringLiteral("CPE time constant"), 1e-3));
            }
            out.append(buildParameterRow(inst, QStringLiteral("n"), QString(),
                                         QStringLiteral("CPE exponent"), 0.8, true, true));
        } else if (sym == QLatin1String("Zarc")) {
            const double r = inst.values.value(QStringLiteral("R"), 1000.0);
            const double tau = inst.values.value(QStringLiteral("tau"), 1.0);
            const double n = inst.values.value(QStringLiteral("n"), 0.95);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Polarization resistance"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("tau"), QStringLiteral("s"),
                                  QStringLiteral("CPE time constant"), tau, 1e-24, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("CPE exponent"), n, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("W") || sym == QLatin1String("Wo")
                   || sym == QLatin1String("Ws")) {
            const double y = inst.values.value(QStringLiteral("Y"),
                                               sym == QLatin1String("W") ? 1e-3 : 1.0);
            const double n = inst.values.value(QStringLiteral("n"), 0.5);
            out.append(parameterRow(inst, QStringLiteral("Y"),
                                  sym == QLatin1String("W") ? QStringLiteral("S·s^n")
                                                            : QStringLiteral("S"),
                                  QStringLiteral("Warburg admittance"), y, 1e-24, kInf, true,
                                  false));
            if (sym != QLatin1String("W")) {
                const double b = inst.values.value(QStringLiteral("B"), 1.0);
                out.append(parameterRow(inst, QStringLiteral("B"), QStringLiteral("s^n"),
                                      QStringLiteral("Warburg time constant"), b, 0.0, kInf,
                                      true, false));
            }
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("Warburg phase exponent"), n, 0.0, 1.0, true,
                                  true));
        } else if (EisElementRegistry::instance().isBuiltinTlmVariant(sym)) {
            appendTlmParameterRows(inst, sym, &out);
        }
    }
    return out;
}

} // namespace EisImpDetail

} // namespace Ms
