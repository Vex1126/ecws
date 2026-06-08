#include "EisImpedanceCore.h"

#include "EisElementRegistry.h"

#include <QtGlobal>

#include <QSet>

#include <algorithm>
#include <cmath>
#include <complex>

namespace Ms {

namespace {

using Complex = std::complex<double>;

constexpr double kInf = 1e300;

void applyDefaultsForSymbol(const QString &symbol, QHash<QString, double> *values);

EisCdcAst normalizedCircuitAst(const QString &cdc, QString *errorOut);

struct ParamLimitMeta {
    double lower = 0.0;
    double upper = kInf;
    bool lowerEnabled = false;
    bool upperEnabled = false;
    bool fixed = false;
    QString label;
};

struct ElementInstance {
    QString name;
    QString symbol;
    QString subCdc;
    QHash<QString, double> values;
    QHash<QString, ParamLimitMeta> paramMeta;
    /** pyimpspec Tlm Container slots: X_1, X_2, Z_A, Z_B, Zeta */
    QHash<QString, QString> tlmSubCircuits;
    QString rawExtendedSuffix;
};

Complex seriesCombine(const QVector<Complex> &parts)
{
    Complex z(0.0, 0.0);
    for (const Complex &p : parts)
        z += p;
    return z;
}

Complex parallelCombine(const QVector<Complex> &parts)
{
    Complex y(0.0, 0.0);
    for (const Complex &p : parts) {
        if (std::abs(p) < 1e-30)
            return Complex(1e30, 0.0);
        y += 1.0 / p;
    }
    if (std::abs(y) < 1e-30)
        return Complex(1e30, 0.0);
    return 1.0 / y;
}

Complex cpeImpedance(double omega, double T, double n)
{
    if (omega <= 0 || T <= 0)
        return Complex(1e30, 0.0);
    const double mag = std::pow(omega, n);
    const double phi = n * (M_PI * 0.5);
    const Complex denom = T * mag * std::exp(Complex(0.0, phi));
    return 1.0 / denom;
}

Complex warburgSemiInfinite(double omega, double R, double T)
{
    if (omega <= 0 || R <= 0 || T <= 0)
        return Complex(0.0, 0.0);
    const Complex jwT(0.0, omega * T);
    const Complex root = std::sqrt(jwT);
    if (std::abs(root) < 1e-30)
        return Complex(R, 0.0);
    return R / root;
}

Complex warburgFiniteOpen(double omega, double R, double T)
{
    if (omega <= 0 || R <= 0 || T <= 0)
        return Complex(0.0, 0.0);
    const Complex u = std::sqrt(Complex(0.0, omega * T));
    if (std::abs(u) < 1e-30)
        return Complex(R, 0.0);
    const Complex th = std::tanh(u);
    if (std::abs(th) < 1e-30)
        return Complex(1e30, 0.0);
    return (R / u) / th;
}

Complex warburgFiniteShort(double omega, double R, double T)
{
    if (omega <= 0 || R <= 0 || T <= 0)
        return Complex(0.0, 0.0);
    const Complex u = std::sqrt(Complex(0.0, omega * T));
    if (std::abs(u) < 1e-30)
        return Complex(R, 0.0);
    return (R / u) * std::tanh(u);
}

Complex jOmegaPow(double omega, double exponent)
{
    if (omega <= 0)
        return Complex(0.0, 0.0);
    const double mag = std::pow(omega, exponent);
    const double phi = exponent * (M_PI * 0.5);
    return mag * std::exp(Complex(0.0, phi));
}

double paramValue(const QHash<QString, double> &values, const QStringList &keys, double fallback)
{
    for (const QString &key : keys) {
        if (values.contains(key))
            return values.value(key);
    }
    return fallback;
}

Complex complexCoth(const Complex &z)
{
    if (std::abs(z) < 1e-14)
        return Complex(1e30, 0.0);
    const Complex th = std::tanh(z);
    if (std::abs(th) < 1e-30)
        return Complex(1e30, 0.0);
    return Complex(1.0, 0.0) / th;
}

/** s = jω · (L² R_i Y)^(1 + 1/n) — pyimpspec blocking porous-electrode scale. */
Complex tlmBlockingScale(double omega, double ri, double y, double n, double len)
{
    if (omega <= 0 || ri <= 0 || y <= 0 || len <= 0 || n <= 0)
        return Complex(0.0, 0.0);
    const double geom = std::pow(len * len * ri * y, 1.0 + 1.0 / n);
    return Complex(0.0, omega) * geom;
}

Complex tlmPorousBlockingOpen(double omega, double ri, double y, double n, double len)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    if (std::abs(s) < 1e-30)
        return Complex(ri, 0.0);
    const Complex u = std::pow(s, n / 2.0);
    return ri * std::pow(s, -n / 2.0) * complexCoth(u);
}

Complex tlmPorousBlockingShort(double omega, double ri, double y, double n, double len)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    if (std::abs(s) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex u = std::pow(s, n / 2.0);
    const Complex den = u * complexCoth(u);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return ri / den;
}

Complex tlmPorousBlockingCpe(double omega, double ri, double y, double n, double len, double yB,
                             double nB)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    const Complex u = std::pow(s, n / 2.0);
    const Complex uc = u * complexCoth(u);
    Complex zb = ri * yB * jOmegaPow(omega, nB);
    if (std::abs(zb) < 1e-30)
        zb = Complex(1e-30, 0.0);
    const Complex num = Complex(1.0, 0.0) + uc / zb;
    const Complex den = uc + std::pow(s, n) / zb;
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return ri * num / den;
}

Complex tlmNonblockingLambda(double omega, double ri, double rct, double y, double n)
{
    if (omega <= 0 || ri <= 0 || rct <= 0 || y <= 0 || n <= 0)
        return Complex(0.0, 0.0);
    const Complex den = ri * (rct * y * jOmegaPow(omega, n) + Complex(1.0, 0.0));
    if (std::abs(den) < 1e-30)
        return Complex(0.0, 0.0);
    return std::sqrt(Complex(rct, 0.0) / den);
}

Complex tlmPorousNonblockingShort(double omega, double ri, double rct, double y, double n,
                                  double len)
{
    const Complex lambda = tlmNonblockingLambda(omega, ri, rct, y, n);
    if (std::abs(lambda) < 1e-30)
        return Complex(1e30, 0.0);
    return ri * lambda * std::tanh(Complex(len, 0.0) / lambda);
}

Complex tlmPorousNonblockingOpen(double omega, double ri, double rct, double y, double n,
                                 double len)
{
    if (omega <= 0 || ri <= 0 || rct <= 0 || y <= 0 || len <= 0 || n <= 0)
        return Complex(1e30, 0.0);
    const double rcBase = std::pow(rct * y, 1.0 + 1.0 / n);
    const Complex wScaled = Complex(0.0, omega) * rcBase;
    const Complex p = std::pow(wScaled, n) + Complex(1.0, 0.0);
    if (std::abs(p) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex zCore = std::sqrt(Complex(rct * ri, 0.0) / p);

    const double lBase = std::pow(len * len * ri * y, 1.0 + 1.0 / n);
    const double rcOverL = std::pow(rct * y / len, 1.0 + 1.0 / n);
    const Complex ratio = Complex(rcOverL / lBase, 0.0);
    const Complex factor = std::pow(ratio, n / 2.0);
    if (std::abs(factor) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex cothArg = std::sqrt(p) / factor;
    return zCore * complexCoth(cothArg);
}

Complex tlmPorousNonblockingCpe(double omega, double ri, double rct, double y, double n, double len,
                                double rB, double yB, double nB)
{
    const Complex lambda = tlmNonblockingLambda(omega, ri, rct, y, n);
    if (std::abs(lambda) < 1e-30)
        return Complex(1e30, 0.0);
    const Complex ctTerm = rct * y * jOmegaPow(omega, n) + Complex(1.0, 0.0);
    const Complex innerB = rB * yB * jOmegaPow(omega, nB) + Complex(1.0, 0.0);
    const Complex ratio = Complex(len, 0.0) / lambda;
    const Complex c = complexCoth(ratio);
    const Complex num = Complex(rB, 0.0) * c + ri * lambda * innerB;
    const Complex den = Complex(rB, 0.0) * lambda * ctTerm + rct * innerB * c;
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return rct * num / den;
}

void applyTlmDefaults(const QString &symbol, QHash<QString, double> *values)
{
    if (!values->contains(QStringLiteral("R_i"))) {
        if (values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R_i"), values->value(QStringLiteral("R")));
        else
            values->insert(QStringLiteral("R_i"), 1.0);
    }
    if (!values->contains(QStringLiteral("Y")))
        values->insert(QStringLiteral("Y"), 0.005);
    if (!values->contains(QStringLiteral("n")))
        values->insert(QStringLiteral("n"), 0.8);
    if (!values->contains(QStringLiteral("L")))
        values->insert(QStringLiteral("L"), values->value(QStringLiteral("l"), 1.0));

    const QString sym = symbol;
    if (sym == QLatin1String("Tlmbq") || sym == QLatin1String("Tlmnq")) {
        if (!values->contains(QStringLiteral("Y_B")))
            values->insert(QStringLiteral("Y_B"), sym == QLatin1String("Tlmbq") ? 0.01 : 0.1);
        if (!values->contains(QStringLiteral("n_B")))
            values->insert(QStringLiteral("n_B"), sym == QLatin1String("Tlmbq") ? 0.7 : 0.7);
    }
    if (sym == QLatin1String("Tlmno") || sym == QLatin1String("Tlmnq")
        || sym == QLatin1String("Tlmns")) {
        if (!values->contains(QStringLiteral("R_ct")))
            values->insert(QStringLiteral("R_ct"), 3.0);
    }
    if (sym == QLatin1String("Tlmnq")) {
        if (!values->contains(QStringLiteral("R_B")))
            values->insert(QStringLiteral("R_B"), 5.0);
    }
}

Complex tlmVariantImpedance(const QString &sym, const QHash<QString, double> &v, double omega)
{
    const double ri = paramValue(v, {QStringLiteral("R_i"), QStringLiteral("R")}, 1.0);
    const double y = paramValue(v, {QStringLiteral("Y")}, 0.005);
    const double n = paramValue(v, {QStringLiteral("n")}, 0.8);
    const double len = paramValue(v, {QStringLiteral("L"), QStringLiteral("l")}, 1.0);

    if (sym == QLatin1String("Tlmbo"))
        return tlmPorousBlockingOpen(omega, ri, y, n, len);
    if (sym == QLatin1String("Tlmbs"))
        return tlmPorousBlockingShort(omega, ri, y, n, len);
    if (sym == QLatin1String("Tlmbq")) {
        return tlmPorousBlockingCpe(omega, ri, y, n, len,
                                    paramValue(v, {QStringLiteral("Y_B")}, 0.01),
                                    paramValue(v, {QStringLiteral("n_B")}, 0.7));
    }
    const double rct = paramValue(v, {QStringLiteral("R_ct")}, 3.0);
    if (sym == QLatin1String("Tlmno"))
        return tlmPorousNonblockingOpen(omega, ri, rct, y, n, len);
    if (sym == QLatin1String("Tlmns"))
        return tlmPorousNonblockingShort(omega, ri, rct, y, n, len);
    if (sym == QLatin1String("Tlmnq")) {
        return tlmPorousNonblockingCpe(omega, ri, rct, y, n, len,
                                       paramValue(v, {QStringLiteral("R_B")}, 5.0),
                                       paramValue(v, {QStringLiteral("Y_B")}, 0.1),
                                       paramValue(v, {QStringLiteral("n_B")}, 0.7));
    }
    return tlmPorousBlockingOpen(omega, ri, y, n, len);
}

/** G: Z = 1 / (Y · (k + jω)^n) — pyimpspec Gerischer. */
Complex gerischerImpedance(double omega, double Y, double k, double n)
{
    if (omega <= 0 || Y <= 0)
        return Complex(1e30, 0.0);
    const Complex base(k, omega);
    const Complex den = Y * std::pow(base, n);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return 1.0 / den;
}

Complex gerischerAltImpedance(double omega, double R, double tau, double n)
{
    if (omega <= 0 || R <= 0 || tau <= 0)
        return Complex(1e30, 0.0);
    const Complex base(1.0, omega * tau);
    const Complex den = std::pow(base, n);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return R / den;
}

Complex havriliakNegamiImpedance(double omega, double dC, double tau, double a, double b)
{
    if (omega <= 0 || dC <= 0 || tau <= 0)
        return Complex(1e30, 0.0);
    const Complex jwt = jOmegaPow(omega * tau, a);
    const Complex num = std::pow(jwt + Complex(1.0, 0.0), b);
    const Complex den(0.0, omega * dC);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return num / den;
}

Complex havriliakNegamiAltImpedance(double omega, double R, double tau, double a, double b)
{
    if (omega <= 0 || R <= 0 || tau <= 0)
        return Complex(1e30, 0.0);
    const Complex jwt = jOmegaPow(omega * tau, a);
    const Complex den = std::pow(jwt + Complex(1.0, 0.0), b);
    if (std::abs(den) < 1e-30)
        return Complex(1e30, 0.0);
    return R / den;
}

Complex modifiedInductorImpedance(double omega, double L, double n)
{
    if (omega <= 0 || L <= 0)
        return Complex(0.0, 0.0);
    return L * jOmegaPow(omega, n);
}

Complex deLevieImpedance(double omega, double Ri, double Rr, double Y, double n, double d)
{
    if (omega <= 0 || Ri <= 0 || Rr <= 0 || Y <= 0 || d <= 0)
        return Complex(1e30, 0.0);
    const Complex inner = Y * jOmegaPow(omega, n) + Complex(1.0, 0.0);
    const Complex sqrtInner = std::sqrt(inner);
    if (std::abs(sqrtInner) < 1e-30)
        return Complex(1e30, 0.0);
    const double ratio = std::sqrt(Ri / Rr);
    const Complex arg = ratio * d * sqrtInner;
    const Complex th = std::tanh(arg);
    if (std::abs(th) < 1e-30)
        return Complex(1e30, 0.0);
    return (std::sqrt(Ri * Rr) / th) / sqrtInner;
}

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
        subCircuits->insert(QStringLiteral("Zeta"), QStringLiteral("[Q]"));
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

void applyDefaultsForSymbol(const QString &symbol, QHash<QString, double> *values)
{
    if (symbol == QLatin1String("RQ")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("T")))
            values->insert(QStringLiteral("T"), 1e-3);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.8);
    } else if (symbol == QLatin1String("RL")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("L")))
            values->insert(QStringLiteral("L"), 1.0);
    } else if (symbol == QLatin1String("R")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
    } else if (symbol == QLatin1String("C")) {
        if (!values->contains(QStringLiteral("C")))
            values->insert(QStringLiteral("C"), 1e-6);
    } else if (symbol == QLatin1String("L")) {
        if (!values->contains(QStringLiteral("L")))
            values->insert(QStringLiteral("L"), 1.0);
    } else if (symbol == QLatin1String("G")) {
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), 1.0);
        if (!values->contains(QStringLiteral("k")))
            values->insert(QStringLiteral("k"), 1.0);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.5);
    } else if (symbol == QLatin1String("Ga")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1.0);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.5);
    } else if (symbol == QLatin1String("H")) {
        if (!values->contains(QStringLiteral("dC")))
            values->insert(QStringLiteral("dC"), 1e-6);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("a")))
            values->insert(QStringLiteral("a"), 0.9);
        if (!values->contains(QStringLiteral("b")))
            values->insert(QStringLiteral("b"), 0.9);
    } else if (symbol == QLatin1String("Ha")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1.0);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("a")))
            values->insert(QStringLiteral("a"), 0.7);
        if (!values->contains(QStringLiteral("b")))
            values->insert(QStringLiteral("b"), 0.8);
    } else if (symbol == QLatin1String("La")) {
        if (!values->contains(QStringLiteral("L")))
            values->insert(QStringLiteral("L"), 1e-6);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.95);
    } else if (symbol == QLatin1String("Ls")) {
        if (!values->contains(QStringLiteral("R_i")))
            values->insert(QStringLiteral("R_i"), 10.0);
        if (!values->contains(QStringLiteral("R_r")))
            values->insert(QStringLiteral("R_r"), 1.0);
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), 0.01);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.8);
        if (!values->contains(QStringLiteral("d")))
            values->insert(QStringLiteral("d"), 0.2);
    } else if (symbol == QLatin1String("Q") || symbol == QLatin1String("Zarc")) {
        if (!values->contains(QStringLiteral("T")))
            values->insert(QStringLiteral("T"), 1e-3);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.8);
        if (symbol == QLatin1String("Zarc") && !values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 100.0);
    } else if (symbol == QLatin1String("W") || symbol == QLatin1String("Wo")
               || symbol == QLatin1String("Ws")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 100.0);
        if (!values->contains(QStringLiteral("T")))
            values->insert(QStringLiteral("T"), 1.0);
    } else if (EisElementRegistry::instance().isTlmFamily(symbol)) {
        applyTlmDefaults(symbol, values);
    }
}

QString nextElementName(const QString &symbol, QHash<QString, int> *counters)
{
    const int n = ++(*counters)[symbol];
    return symbol + QString::number(n);
}

void collectElements(const EisCdcAst &node, QHash<QString, int> *counters,
                     QVector<ElementInstance> *out, bool expandUserElements = false)
{
    if (node.kind == EisCdcAstKind::Element) {
        EisElementRegistry::ElementDef def;
        const bool known = EisElementRegistry::instance().lookup(node.element, &def);
        if (expandUserElements && known && def.category == QLatin1String("user")
            && !def.innerCdc.isEmpty()) {
            QString subErr;
            const EisCdcAst subRoot = normalizedCircuitAst(def.innerCdc, &subErr);
            if (subErr.isEmpty()
                && (!subRoot.children.isEmpty() || !subRoot.element.isEmpty())) {
                collectElements(subRoot, counters, out, expandUserElements);
                return;
            }
        }

        ElementInstance inst;
        inst.symbol = node.element;
        inst.name = nextElementName(node.element, counters);
        inst.rawExtendedSuffix = node.extendedSuffix;
        if (node.element == QLatin1String("Tlm")) {
            parseTlmExtendedBlock(node.extendedSuffix, &inst.values, &inst.tlmSubCircuits);
            applyDefaultTlmSubCircuits(&inst.tlmSubCircuits);
            applyTlmDefaults(node.element, &inst.values);
        } else {
            parseExtendedSuffixIntoInstance(node.extendedSuffix, &inst);
            applyDefaultsForSymbol(inst.symbol, &inst.values);
            if (known && !def.innerCdc.isEmpty()) {
                if (def.category == QLatin1String("user"))
                    inst.subCdc = def.innerCdc;
                else if (!def.isContainer)
                    inst.subCdc = def.innerCdc;
            }
        }
        out->append(inst);
        return;
    }
    for (const EisCdcAst &child : node.children)
        collectElements(child, counters, out, expandUserElements);
}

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
    row.insert(QStringLiteral("lower_limit"), lower);
    row.insert(QStringLiteral("upper_limit"), upper);
    row.insert(QStringLiteral("lower_enabled"), lowerEn);
    row.insert(QStringLiteral("upper_enabled"), upperEn);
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
        } else if (sym == QLatin1String("C")) {
            const double c = inst.values.value(QStringLiteral("C"), 1e-6);
            out.append(parameterRow(inst, QStringLiteral("C"), QStringLiteral("F"),
                                  QStringLiteral("Capacitance"), c, 0.0, kInf, true, false));
        } else if (sym == QLatin1String("L")) {
            const double l = inst.values.value(QStringLiteral("L"), 1.0);
            out.append(parameterRow(inst, QStringLiteral("L"), QStringLiteral("H"),
                                  QStringLiteral("Inductance"), l, 0.0, kInf, true, false));
        } else if (sym == QLatin1String("G")) {
            const double y = inst.values.value(QStringLiteral("Y"), 1.0);
            const double k = inst.values.value(QStringLiteral("k"), 1.0);
            const double n = inst.values.value(QStringLiteral("n"), 0.5);
            out.append(parameterRow(inst, QStringLiteral("Y"), QStringLiteral("S·s^n"),
                                  QStringLiteral("Gerischer admittance"), y, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("k"), QStringLiteral("s⁻¹"),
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
                                  QStringLiteral("Modified inductance"), l, 0.0, kInf, true,
                                  false));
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
            const double r = inst.values.value(QStringLiteral("R"), 100.0);
            const double t = inst.values.value(QStringLiteral("T"), 1e-3);
            const double n = inst.values.value(QStringLiteral("n"), 0.8);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Polarization resistance"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("T"), QStringLiteral("s"),
                                  QStringLiteral("CPE time constant"), t, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("n"), QString(),
                                  QStringLiteral("CPE exponent"), n, 0.0, 1.0, true, true));
        } else if (sym == QLatin1String("W") || sym == QLatin1String("Wo")
                   || sym == QLatin1String("Ws")) {
            const double r = inst.values.value(QStringLiteral("R"), 100.0);
            const double t = inst.values.value(QStringLiteral("T"), 1.0);
            out.append(parameterRow(inst, QStringLiteral("R"), QStringLiteral("Ω"),
                                  QStringLiteral("Warburg coefficient"), r, 0.0, kInf, true,
                                  false));
            out.append(parameterRow(inst, QStringLiteral("T"), QStringLiteral("s"),
                                  QStringLiteral("Warburg time constant"), t, 0.0, kInf, true,
                                  false));
        } else if (EisElementRegistry::instance().isBuiltinTlmVariant(sym)) {
            appendTlmParameterRows(inst, sym, &out);
        }
    }
    return out;
}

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

Complex evalSubcircuitCdc(const QString &cdc, double omega);

double extractTlmInterfacialY(const QHash<QString, double> &vals,
                              const QHash<QString, QString> &subs)
{
    double y = paramValue(vals, {QStringLiteral("Y")}, 0.005);
    const QString zeta = subs.value(QStringLiteral("Zeta"), QStringLiteral("[Q]"));
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(zeta, &elem);
    if (elem == QLatin1String("Q") && p.contains(QStringLiteral("Y")))
        y = p.value(QStringLiteral("Y"));
    return y;
}

double extractTlmInterfacialN(const QHash<QString, double> &vals,
                              const QHash<QString, QString> &subs)
{
    double n = paramValue(vals, {QStringLiteral("n")}, 0.8);
    const QString zeta = subs.value(QStringLiteral("Zeta"), QStringLiteral("[Q]"));
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(zeta, &elem);
    if (elem == QLatin1String("Q") && p.contains(QStringLiteral("n")))
        n = p.value(QStringLiteral("n"));
    return n;
}

double extractTlmIonicResistance(const ElementInstance &inst)
{
    const QHash<QString, double> &v = inst.values;
    if (v.contains(QStringLiteral("R_i")))
        return v.value(QStringLiteral("R_i"));
    const QString x1 = inst.tlmSubCircuits.value(QStringLiteral("X_1"), QStringLiteral("[R]"));
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(x1, &elem);
    if (elem == QLatin1String("R"))
        return p.value(QStringLiteral("R"), 1.0);
    return 1.0;
}

Complex evalTlmBoundaryImpedance(const QString &spec, double omega)
{
    if (isTlmBoundaryOpen(spec))
        return Complex(1e30, 0.0);
    if (isTlmBoundaryShort(spec))
        return Complex(0.0, 0.0);
    return evalSubcircuitCdc(wrapSubcircuitCdc(spec), omega);
}

Complex tlmUniformLineTerminated(double omega, double ri, double y, double n, double len,
                                 Complex zLoad)
{
    const Complex s = tlmBlockingScale(omega, ri, y, n, len);
    if (std::abs(s) < 1e-30)
        return Complex(ri, 0.0);
    const Complex u = std::pow(s, n / 2.0);
    if (std::abs(u) < 1e-30)
        return Complex(ri, 0.0);
    const Complex z0 = ri / u;
    const Complex th = std::tanh(u);
    if (std::isinf(zLoad.real()) || std::abs(zLoad) > 1e20)
        return z0 / th;
    if (std::abs(zLoad) < 1e-30)
        return z0 * th;
    return z0 * (zLoad + z0 * th) / (z0 + zLoad * th);
}

bool tlmHasNonblockingConfig(const ElementInstance &inst)
{
    if (inst.values.contains(QStringLiteral("R_ct")))
        return true;
    const QString zeta = inst.tlmSubCircuits.value(QStringLiteral("Zeta"));
    return zeta.contains(QStringLiteral("RQ"), Qt::CaseInsensitive)
           || zeta.contains(QStringLiteral("Zarc"), Qt::CaseInsensitive)
           || zeta.contains(QStringLiteral("(R"), Qt::CaseInsensitive);
}

void extractInnerBoundaryCpe(const ElementInstance &inst, const QString &zB, double *yB,
                             double *nB)
{
    *yB = paramValue(inst.values, {QStringLiteral("Y_B")}, 0.01);
    *nB = paramValue(inst.values, {QStringLiteral("n_B")}, 0.7);
    if (zB.isEmpty())
        return;
    QString elem;
    const QHash<QString, double> p = paramsFromSingleElementSubcircuit(zB, &elem);
    if (elem == QLatin1String("Q")) {
        if (p.contains(QStringLiteral("Y")))
            *yB = p.value(QStringLiteral("Y"));
        if (p.contains(QStringLiteral("n")))
            *nB = p.value(QStringLiteral("n"));
    }
}

Complex tlmContainerImpedance(const ElementInstance &inst, double omega)
{
    const double len = paramValue(inst.values, {QStringLiteral("L"), QStringLiteral("l")}, 1.0);
    const double ri = extractTlmIonicResistance(inst);
    const double y = extractTlmInterfacialY(inst.values, inst.tlmSubCircuits);
    const double n = extractTlmInterfacialN(inst.values, inst.tlmSubCircuits);
    const QString zB = inst.tlmSubCircuits.value(QStringLiteral("Z_B"));

    if (tlmHasNonblockingConfig(inst)) {
        const double rct = paramValue(inst.values, {QStringLiteral("R_ct")}, 3.0);
        if (isTlmBoundaryShort(zB))
            return tlmPorousNonblockingShort(omega, ri, rct, y, n, len);
        if (tlmSubcircuitLooksLikeCpe(zB)) {
            double yB = 0.01;
            double nB = 0.7;
            extractInnerBoundaryCpe(inst, zB, &yB, &nB);
            const double rB = paramValue(inst.values, {QStringLiteral("R_B")}, 5.0);
            return tlmPorousNonblockingCpe(omega, ri, rct, y, n, len, rB, yB, nB);
        }
        return tlmPorousNonblockingOpen(omega, ri, rct, y, n, len);
    }

    if (tlmSubcircuitLooksLikeCpe(zB) && !isTlmBoundaryShort(zB)) {
        double yB = 0.01;
        double nB = 0.7;
        extractInnerBoundaryCpe(inst, zB, &yB, &nB);
        return tlmPorousBlockingCpe(omega, ri, y, n, len, yB, nB);
    }
    if (isTlmBoundaryShort(zB))
        return tlmPorousBlockingShort(omega, ri, y, n, len);

    const Complex zLoad = evalTlmBoundaryImpedance(zB, omega);
    return tlmUniformLineTerminated(omega, ri, y, n, len, zLoad);
}

Complex elementImpedance(const ElementInstance &inst, double omega)
{
    if (!inst.subCdc.isEmpty())
        return evalSubcircuitCdc(inst.subCdc, omega);

    const QString sym = inst.symbol;
    const auto &v = inst.values;
    if (sym == QLatin1String("RQ")) {
        const Complex r(v.value(QStringLiteral("R"), 1000.0), 0.0);
        const Complex q = cpeImpedance(omega, v.value(QStringLiteral("T"), 1e-3),
                                       v.value(QStringLiteral("n"), 0.8));
        return parallelCombine({r, q});
    }
    if (sym == QLatin1String("RL")) {
        const Complex r(v.value(QStringLiteral("R"), 1000.0), 0.0);
        const Complex l(0.0, omega * v.value(QStringLiteral("L"), 1.0));
        return parallelCombine({r, l});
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
            return cpeImpedance(omega, 1.0 / y, n);
        }
        return cpeImpedance(omega, v.value(QStringLiteral("T"), 1e-3), n);
    }
    if (sym == QLatin1String("Zarc")) {
        const Complex r(v.value(QStringLiteral("R"), 100.0), 0.0);
        const Complex cpe =
            cpeImpedance(omega, v.value(QStringLiteral("T"), 1e-3), v.value(QStringLiteral("n"), 0.8));
        return parallelCombine({r, cpe});
    }
    if (sym == QLatin1String("W"))
        return warburgSemiInfinite(omega, v.value(QStringLiteral("R"), 100.0),
                                   v.value(QStringLiteral("T"), 1.0));
    if (sym == QLatin1String("Wo"))
        return warburgFiniteOpen(omega, v.value(QStringLiteral("R"), 100.0),
                                 v.value(QStringLiteral("T"), 1.0));
    if (sym == QLatin1String("Ws"))
        return warburgFiniteShort(omega, v.value(QStringLiteral("R"), 100.0),
                                  v.value(QStringLiteral("T"), 1.0));
    if (sym == QLatin1String("Tlm"))
        return tlmContainerImpedance(inst, omega);
    if (EisElementRegistry::instance().isBuiltinTlmVariant(sym))
        return tlmVariantImpedance(sym, v, omega);
    return Complex(1e30, 0.0);
}

class EvalContext
{
public:
    explicit EvalContext(const QVector<ElementInstance> &instances) : m_instances(instances) {}

    Complex eval(const EisCdcAst &node)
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

    void setOmega(double o) { m_omega = o; }

private:
    QVector<ElementInstance> m_instances;
    int m_index = 0;
    double m_omega = 0.0;
};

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
    EisCdcAst root = ast;
    if (root.kind == EisCdcAstKind::Element)
        root = EisCdcAst{EisCdcAstKind::Series, {}, {}, {root}};
    return root;
}

} // namespace

bool EisImpedanceCore::isElementSupportedInCpp(const QString &symbol)
{
    if (symbol == QLatin1String("RQ") || symbol == QLatin1String("RL"))
        return true;
    EisElementRegistry::ElementDef def;
    if (!EisElementRegistry::instance().lookup(symbol, &def))
        return false;
    if (def.isContainer)
        return true;
    if (def.category == QLatin1String("user") && !def.innerCdc.isEmpty())
        return true;
    return def.cppImpedance;
}

QVector<double> EisImpedanceCore::defaultFrequencyLine(const QVector<double> &markerFrequencies,
                                                        int numPerDecade)
{
    Q_UNUSED(markerFrequencies);
    const double fmax = 1e6;
    const double fmin = 1e-3;
    const double logMin = std::log10(fmin);
    const double logMax = std::log10(fmax);
    const int decades = std::max(1, static_cast<int>(std::ceil(logMax - logMin)));
    const int count = std::max(2, decades * std::max(1, numPerDecade) + 1);
    QVector<double> out;
    out.reserve(count);
    for (int i = 0; i < count; ++i) {
        const double t = static_cast<double>(i) / static_cast<double>(count - 1);
        out.append(std::pow(10.0, logMin + t * (logMax - logMin)));
    }
    return out;
}

QVector<double> EisImpedanceCore::interpolateFrequencyLine(const QVector<double> &markerFrequencies,
                                                           int numPerDecade)
{
    if (markerFrequencies.size() < 2)
        return markerFrequencies;
    QVector<double> sorted = markerFrequencies;
    std::sort(sorted.begin(), sorted.end(), std::greater<double>());
    const double fmin = sorted.last();
    const double fmax = sorted.first();
    if (fmin <= 0 || fmax <= 0)
        return markerFrequencies;
    const double logMin = std::log10(fmin);
    const double logMax = std::log10(fmax);
    const int decades = std::max(1, static_cast<int>(std::ceil(logMax - logMin)));
    const int count = std::max(static_cast<int>(sorted.size()), decades * std::max(1, numPerDecade) + 1);
    QVector<double> out;
    out.reserve(count);
    for (int i = 0; i < count; ++i) {
        const double t = static_cast<double>(i) / static_cast<double>(count - 1);
        out.append(std::pow(10.0, logMax + t * (logMin - logMax)));
    }
    return out;
}

EisImpedanceCore::CircuitParametersResult EisImpedanceCore::circuitParameters(const QString &basicCdc)
{
    CircuitParametersResult result;
    QString err;
    const EisCdcAst root = normalizedCircuitAst(basicCdc, &err);
    if (root.children.isEmpty() && root.element.isEmpty()) {
        result.error = err.isEmpty() ? QStringLiteral("Invalid CDC") : err;
        return result;
    }

    QHash<QString, int> counters;
    QVector<ElementInstance> instances;
    collectElements(root, &counters, &instances, true);
    for (const ElementInstance &inst : instances) {
        if (!isElementSupportedInCpp(inst.symbol)) {
            result.error = QStringLiteral("Element %1 is not supported in C++ preview (use pyimpspec)")
                                 .arg(inst.symbol);
            return result;
        }
    }

    result.parameters = parametersFromInstances(instances);
    result.basicCdc = basicCdc.trimmed();
    result.extendedCdc = buildExtendedCdcFromAst(root, instances);
    result.ok = !result.parameters.isEmpty();
    if (!result.ok)
        result.error = QStringLiteral("No parameters for circuit");
    return result;
}

EisImpedanceCore::SimulateResult EisImpedanceCore::simulate(const QString &basicCdc,
                                                            const QVariantList &parameters,
                                                            const QVector<double> &markerFrequencies,
                                                            int numPerDecade)
{
    SimulateResult result;
    QString err;
    const EisCdcAst root = normalizedCircuitAst(basicCdc, &err);
    if (root.children.isEmpty() && root.element.isEmpty()) {
        result.error = err.isEmpty() ? QStringLiteral("Invalid CDC") : err;
        return result;
    }

    QHash<QString, int> counters;
    QVector<ElementInstance> instances;
    collectElements(root, &counters, &instances);
    for (const ElementInstance &inst : instances) {
        if (!isElementSupportedInCpp(inst.symbol)) {
            result.error = QStringLiteral("Element %1 is not supported in C++ preview").arg(inst.symbol);
            return result;
        }
    }
    applyParameterOverrides(&instances, parameters);

    QVector<double> line =
        markerFrequencies.isEmpty()
            ? defaultFrequencyLine(markerFrequencies, numPerDecade)
            : interpolateFrequencyLine(markerFrequencies, numPerDecade);
    if (line.isEmpty())
        line = defaultFrequencyLine({}, numPerDecade);

    QVariantList lineRows;
    lineRows.reserve(line.size());
    int rowIndex = 1;
    for (double f : line) {
        EvalContext ctx(instances);
        ctx.setOmega(2.0 * M_PI * f);
        const Complex z = ctx.eval(root);
        lineRows.append(spectrumRow(rowIndex++, f, z));
    }

    QVariantList markerRows;
    if (!markerFrequencies.isEmpty()) {
        int mi = 1;
        for (double f : markerFrequencies) {
            if (f <= 0)
                continue;
            EvalContext ctx(instances);
            ctx.setOmega(2.0 * M_PI * f);
            markerRows.append(spectrumRow(mi++, f, ctx.eval(root)));
        }
    }

    result.markerRows = markerRows;
    result.lineRows = lineRows;
    result.extendedCdc = buildExtendedCdcFromAst(root, instances);
    result.ok = true;
    return result;
}

} // namespace Ms
