#pragma once

#include "EisCdcAst.h"
#include "EisElementRegistry.h"

#include <QHash>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

#include <complex>

namespace Ms {
namespace EisImpDetail {

using Complex = std::complex<double>;

constexpr double kInf = 1e300;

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
    QHash<QString, QString> tlmSubCircuits;
    QString rawExtendedSuffix;
};

class EvalContext
{
public:
    explicit EvalContext(const QVector<ElementInstance> &instances);

    Complex eval(const EisCdcAst &node);
    void setOmega(double o);

private:
    QVector<ElementInstance> m_instances;
    int m_index = 0;
    double m_omega = 0.0;
};

Complex seriesCombine(const QVector<Complex> &parts);
Complex parallelCombine(const QVector<Complex> &parts);
Complex cpeImpedance(double omega, double T, double n);
Complex warburgSemiInfinite(double omega, double Y, double n);
Complex warburgFiniteOpen(double omega, double Y, double B, double n);
Complex warburgFiniteShort(double omega, double Y, double B, double n);
Complex jOmegaPow(double omega, double exponent);
double paramValue(const QHash<QString, double> &values, const QStringList &keys, double fallback);
Complex complexCoth(const Complex &z);
Complex tlmBlockingScale(double omega, double ri, double y, double n, double len);
Complex tlmPorousBlockingOpen(double omega, double ri, double y, double n, double len);
Complex tlmPorousBlockingShort(double omega, double ri, double y, double n, double len);
Complex tlmPorousBlockingCpe(double omega, double ri, double y, double n, double len, double yB, double nB);
Complex tlmNonblockingLambda(double omega, double ri, double rct, double y, double n);
Complex tlmPorousNonblockingShort(double omega, double ri, double rct, double y, double n, double len);
Complex tlmPorousNonblockingOpen(double omega, double ri, double rct, double y, double n, double len);
Complex tlmPorousNonblockingCpe(double omega, double ri, double rct, double y, double n, double len, double rB, double yB, double nB);
void applyTlmDefaults(const QString &symbol, QHash<QString, double> *values);
Complex tlmVariantImpedance(const QString &sym, const QHash<QString, double> &v, double omega);
Complex gerischerImpedance(double omega, double Y, double k, double n);
Complex gerischerAltImpedance(double omega, double R, double tau, double n);
Complex havriliakNegamiImpedance(double omega, double dC, double tau, double a, double b);
Complex havriliakNegamiAltImpedance(double omega, double R, double tau, double a, double b);
Complex modifiedInductorImpedance(double omega, double L, double n);
Complex deLevieImpedance(double omega, double Ri, double Rr, double Y, double n, double d);
QHash<QString, double> parseExtendedBlock(const QString &suffix);
void parseExtendedSuffixIntoInstance(const QString &suffix, ElementInstance *inst);
void parseTlmExtendedBlock(const QString &suffix, QHash<QString, double> *values,
                           QHash<QString, QString> *subCircuits);
void applyDefaultTlmSubCircuits(QHash<QString, QString> *subCircuits);
void applyDefaultsForSymbol(const QString &symbol, QHash<QString, double> *values);
QString nextElementName(const QString &symbol, QHash<QString, int> *counters);
void collectElements(const EisCdcAst &node, QHash<QString, int> *counters, QVector<ElementInstance> *out, bool expandUserElements = false);
QString formatExtendedBlock(const QHash<QString, double> &values);
QString serializeAstWithExtended(const EisCdcAst &node, const QVector<ElementInstance> &instances, int *index);
QString wrapSubcircuitCdc(QString cdc);
bool isTlmBoundaryShort(const QString &spec);
bool isTlmBoundaryOpen(const QString &spec);
bool tlmSubcircuitLooksLikeCpe(const QString &spec);
QHash<QString, double> paramsFromSingleElementSubcircuit(const QString &cdc, QString *elementOut);
QVariantList parametersFromInstances(const QVector<ElementInstance> &instances);
void applyParameterOverrides(QVector<ElementInstance> *instances, const QVariantList &parameters);
QString buildExtendedCdcFromAst(const EisCdcAst &root, const QVector<ElementInstance> &instances);
Complex evalSubcircuitCdc(const QString &cdc, double omega);
Complex elementImpedance(const ElementInstance &inst, double omega);
Complex tlmContainerImpedance(const ElementInstance &inst, double omega);
QVariantMap spectrumRow(int index, double freq, const Complex &z);
EisCdcAst normalizedCircuitAst(const QString &cdc, QString *errorOut);

} // namespace EisImpDetail
} // namespace Ms
