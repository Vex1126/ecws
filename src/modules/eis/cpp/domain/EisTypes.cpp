#include "EisTypes.h"

namespace Ms {

QString cnlsMethodToString(EisCnlsMethod method)
{
    switch (method) {
    case EisCnlsMethod::LeastSq:
        return QStringLiteral("leastsq");
    case EisCnlsMethod::LeastSquares:
        return QStringLiteral("least_squares");
    case EisCnlsMethod::Bfgs:
        return QStringLiteral("bfgs");
    case EisCnlsMethod::Auto:
    default:
        return QStringLiteral("auto");
    }
}

QString fitWeightToString(EisFitWeight weight)
{
    switch (weight) {
    case EisFitWeight::Proportional:
        return QStringLiteral("proportional");
    case EisFitWeight::Modulus:
        return QStringLiteral("modulus");
    case EisFitWeight::Unity:
        return QStringLiteral("unity");
    case EisFitWeight::Boukamp:
        return QStringLiteral("boukamp");
    case EisFitWeight::Auto:
    default:
        return QStringLiteral("auto");
    }
}

EisCnlsMethod cnlsMethodFromString(const QString &value)
{
    const QString v = value.trimmed().toLower();
    if (v == QStringLiteral("leastsq"))
        return EisCnlsMethod::LeastSq;
    if (v == QStringLiteral("least_squares"))
        return EisCnlsMethod::LeastSquares;
    if (v == QStringLiteral("bfgs"))
        return EisCnlsMethod::Bfgs;
    return EisCnlsMethod::Auto;
}

EisFitWeight fitWeightFromString(const QString &value)
{
    const QString v = value.trimmed().toLower();
    if (v == QStringLiteral("proportional"))
        return EisFitWeight::Proportional;
    if (v == QStringLiteral("modulus"))
        return EisFitWeight::Modulus;
    if (v == QStringLiteral("unity"))
        return EisFitWeight::Unity;
    if (v == QStringLiteral("boukamp"))
        return EisFitWeight::Boukamp;
    return EisFitWeight::Auto;
}

QStringList cnlsMethodLabels()
{
    return {QStringLiteral("Auto (LM)"), QStringLiteral("Levenberg-Marquardt"),
            QStringLiteral("Least squares (LM)"), QStringLiteral("BFGS (LM)")};
}

QStringList fitWeightLabels()
{
    return {QStringLiteral("Auto"), QStringLiteral("Proportional"),
            QStringLiteral("Modulus"), QStringLiteral("Unity"), QStringLiteral("Boukamp")};
}

} // namespace Ms
