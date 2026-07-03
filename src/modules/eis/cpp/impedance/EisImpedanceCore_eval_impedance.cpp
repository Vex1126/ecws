#include "EisImpedanceCoreInternal.h"

#include <cmath>

namespace Ms {

namespace EisImpDetail {

Complex elementImpedance(const ElementInstance &inst, double omega)
{
    if (!inst.subCdc.isEmpty())
        return evalSubcircuitCdc(inst.subCdc, omega);

    const QString sym = inst.symbol;
    const auto &v = inst.values;
    if (sym == QLatin1String("RQ")) {
        const double r = v.value(QStringLiteral("R"), 1000.0);
        const double tau = v.value(QStringLiteral("T"), 1e-3);
        const double n = v.value(QStringLiteral("n"), 0.8);
        if (r < 0 || tau <= 0 || n < 0 || n > 1)
            return Complex(1e30, 0.0);
        // DearEIS ZARC/RQ time-constant form: R / (1 + (j*w*tau)^n).
        return r / (Complex(1.0, 0.0)
                    + std::pow(Complex(0.0, omega * tau), n));
    }
    if (sym == QLatin1String("RL")) {
        const Complex r(v.value(QStringLiteral("R"), 1000.0), 0.0);
        const Complex l(0.0, omega * v.value(QStringLiteral("L"), 1.0));
        return parallelCombine({r, l});
    }
    if (sym == QLatin1String("RW")) {
        const Complex r(v.value(QStringLiteral("R"), 1000.0), 0.0);
        return r + warburgSemiInfinite(omega, v.value(QStringLiteral("Y"), 1e-3),
                                       v.value(QStringLiteral("n"), 0.5));
    }
    if (sym == QLatin1String("RC")) {
        const Complex r(v.value(QStringLiteral("R"), 1000.0), 0.0);
        const double c = v.value(QStringLiteral("C"), 1e-6);
        if (omega <= 0 || c <= 0)
            return r;
        return r + Complex(0.0, -1.0 / (omega * c));
    }
    if (sym == QLatin1String("R"))
        return Complex(v.value(QStringLiteral("R"), 1000.0), 0.0);
    if (sym == QLatin1String("C")) {
        const double c = v.value(QStringLiteral("C"), 1e-6);
        if (omega <= 0 || c <= 0)
            return Complex(0.0, -1e30);
        return Complex(0.0, -1.0 / (omega * c));
    }
    if (sym == QLatin1String("L")) {
        const double l = v.value(QStringLiteral("L"), 1.0);
        return Complex(0.0, omega * l);
    }
    if (sym == QLatin1String("G")) {
        return gerischerImpedance(
            omega, paramValue(v, {QStringLiteral("Y")}, 1.0),
            paramValue(v, {QStringLiteral("k")}, 1.0),
            paramValue(v, {QStringLiteral("n")}, 0.5));
    }
    if (sym == QLatin1String("Ga")) {
        return gerischerAltImpedance(
            omega, paramValue(v, {QStringLiteral("R")}, 1.0),
            paramValue(v, {QStringLiteral("tau"), QStringLiteral("T")}, 1.0),
            paramValue(v, {QStringLiteral("n")}, 0.5));
    }
    if (sym == QLatin1String("H")) {
        return havriliakNegamiImpedance(
            omega, paramValue(v, {QStringLiteral("dC"), QStringLiteral("C")}, 1e-6),
            paramValue(v, {QStringLiteral("tau"), QStringLiteral("T")}, 1.0),
            paramValue(v, {QStringLiteral("a"), QStringLiteral("alpha")}, 0.9),
            paramValue(v, {QStringLiteral("b"), QStringLiteral("beta")}, 0.9));
    }
    if (sym == QLatin1String("Ha")) {
        return havriliakNegamiAltImpedance(
            omega, paramValue(v, {QStringLiteral("R")}, 1.0),
            paramValue(v, {QStringLiteral("tau"), QStringLiteral("T")}, 1.0),
            paramValue(v, {QStringLiteral("a"), QStringLiteral("alpha")}, 0.7),
            paramValue(v, {QStringLiteral("b"), QStringLiteral("beta")}, 0.8));
    }
    if (sym == QLatin1String("La")) {
        return modifiedInductorImpedance(omega, v.value(QStringLiteral("L"), 1e-6),
                                         v.value(QStringLiteral("n"), 0.95));
    }
    if (sym == QLatin1String("Ls")) {
        return deLevieImpedance(omega, v.value(QStringLiteral("R_i"), 10.0),
                                v.value(QStringLiteral("R_r"), 1.0),
                                v.value(QStringLiteral("Y"), 0.01),
                                v.value(QStringLiteral("n"), 0.8),
                                v.value(QStringLiteral("d"), 0.2));
    }
    if (sym == QLatin1String("Q")) {
        const double n = v.value(QStringLiteral("n"), 0.8);
        if (v.contains(QStringLiteral("Y"))) {
            const double y = v.value(QStringLiteral("Y"));
            if (y <= 0)
                return Complex(1e30, 0.0);
            return cpeImpedance(omega, y, n);
        }
        return cpeImpedance(omega, v.value(QStringLiteral("T"), 1e-3), n);
    }
    if (sym == QLatin1String("Zarc")) {
        const double r = v.value(QStringLiteral("R"), 1000.0);
        const double tau = paramValue(v, {QStringLiteral("tau"), QStringLiteral("T")}, 1.0);
        const double n = v.value(QStringLiteral("n"), 0.95);
        if (r < 0 || tau <= 0 || n < 0 || n > 1)
            return Complex(1e30, 0.0);
        return r / (Complex(1.0, 0.0)
                    + std::pow(Complex(0.0, omega * tau), n));
    }
    if (sym == QLatin1String("W"))
        return warburgSemiInfinite(omega, v.value(QStringLiteral("Y"), 1e-3),
                                   v.value(QStringLiteral("n"), 0.5));
    if (sym == QLatin1String("Wo"))
        return warburgFiniteOpen(omega, v.value(QStringLiteral("Y"), 1.0),
                                 v.value(QStringLiteral("B"), 1.0),
                                 v.value(QStringLiteral("n"), 0.5));
    if (sym == QLatin1String("Ws"))
        return warburgFiniteShort(omega, v.value(QStringLiteral("Y"), 1.0),
                                  v.value(QStringLiteral("B"), 1.0),
                                  v.value(QStringLiteral("n"), 0.5));
    if (sym == QLatin1String("Tlm"))
        return tlmContainerImpedance(inst, omega);
    if (EisElementRegistry::instance().isBuiltinTlmVariant(sym))
        return tlmVariantImpedance(sym, v, omega);
    return Complex(1e30, 0.0);
}

EvalContext::EvalContext(const QVector<ElementInstance> &instances) : m_instances(instances) {}

Complex EvalContext::eval(const EisCdcAst &node)
{
    if (node.kind == EisCdcAstKind::Element) {
        if (m_index >= m_instances.size())
            return Complex(0.0, 0.0);
        return elementImpedance(m_instances.at(m_index++), m_omega);
    }
    if (node.kind == EisCdcAstKind::Series) {
        QVector<Complex> parts;
        parts.reserve(node.children.size());
        for (const EisCdcAst &child : node.children)
            parts.append(eval(child));
        return seriesCombine(parts);
    }
    QVector<Complex> parts;
    parts.reserve(node.children.size());
    for (const EisCdcAst &child : node.children)
        parts.append(eval(child));
    return parallelCombine(parts);
}

void EvalContext::setOmega(double o)
{
    m_omega = o;
}

EisCdcAst normalizedCircuitAst(const QString &cdc, QString *errorOut);

Complex evalSubcircuitCdc(const QString &cdc, double omega)
{
    QString err;
    const EisCdcAst root = normalizedCircuitAst(cdc, &err);
    if (root.children.isEmpty() && root.element.isEmpty())
        return Complex(1e30, 0.0);
    QHash<QString, int> counters;
    QVector<ElementInstance> instances;
    collectElements(root, &counters, &instances);
    EvalContext ctx(instances);
    ctx.setOmega(omega);
    return ctx.eval(root);
}

QVariantMap spectrumRow(int index, double freq, const Complex &z)
{
    const double re = z.real();
    const double im = z.imag();
    const double mod = std::abs(z);
    const double phaseDeg = std::atan2(im, re) * 180.0 / M_PI;
    QVariantMap row;
    row.insert(QStringLiteral("index"), index);
    row.insert(QStringLiteral("freq"), freq);
    row.insert(QStringLiteral("re"), re);
    row.insert(QStringLiteral("negIm"), -im);
    row.insert(QStringLiteral("mod"), mod);
    row.insert(QStringLiteral("negPhase"), -phaseDeg);
    row.insert(QStringLiteral("hidden"), false);
    return row;
}

// DearEIS CDC shorthand: RQ/RL = parallel (R||Q, R||L); RW = series (R+W).
static EisCdcAst expandParallelShorthand(const EisCdcAst &node)
{
    if (node.kind == EisCdcAstKind::Element && node.extendedSuffix.isEmpty()
        && (node.element == QLatin1String("RQ") || node.element == QLatin1String("RL"))) {
        EisCdcAst r{EisCdcAstKind::Element, QStringLiteral("R"), {}, {}};
        EisCdcAst reactive{EisCdcAstKind::Element,
                           node.element == QLatin1String("RQ") ? QStringLiteral("Q")
                                                               : QStringLiteral("L"),
                           {}, {}};
        return EisCdcAst{EisCdcAstKind::Parallel, {}, {}, {r, reactive}};
    }
    if (node.kind == EisCdcAstKind::Element
        && node.element == QLatin1String("RW")) {
        EisCdcAst r{EisCdcAstKind::Element, QStringLiteral("R"), node.extendedSuffix, {}};
        EisCdcAst w{EisCdcAstKind::Element, QStringLiteral("W"), {}, {}};
        return EisCdcAst{EisCdcAstKind::Series, {}, {}, {r, w}};
    }
    EisCdcAst expanded = node;
    expanded.children.clear();
    for (const EisCdcAst &child : node.children) {
        const EisCdcAst expandedChild = expandParallelShorthand(child);
        if (expanded.kind == EisCdcAstKind::Series
            && expandedChild.kind == EisCdcAstKind::Series) {
            for (const EisCdcAst &grand : expandedChild.children)
                expanded.children.append(grand);
        } else {
            expanded.children.append(expandedChild);
        }
    }
    return expanded;
}

EisCdcAst normalizedCircuitAst(const QString &cdc, QString *errorOut)
{
    QString err;
    EisCdcAst ast = parseCdcAstTree(cdc, &err);
    if (!err.isEmpty() && ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = err;
        return {};
    }
    if (ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("CDC is empty");
        return {};
    }
    EisCdcAst root = expandParallelShorthand(ast);
    if (root.kind == EisCdcAstKind::Element)
        root = EisCdcAst{EisCdcAstKind::Series, {}, {}, {root}};
    return root;
}


} // namespace EisImpDetail

} // namespace Ms
