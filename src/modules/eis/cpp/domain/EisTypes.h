#pragma once

#include <QString>
#include <QStringList>

namespace Ms {

/** Mirrors deareis.enums.CNLSMethod (subset exposed to QML). */
enum class EisCnlsMethod {
    Auto = 0,
    LeastSq,
    LeastSquares,
    Bfgs,
};

/** Mirrors deareis.enums.Weight (subset). */
enum class EisFitWeight {
    Auto = 0,
    Proportional,
    Modulus,
    Unity,
    Boukamp,
};

QString cnlsMethodToString(EisCnlsMethod method);
QString fitWeightToString(EisFitWeight weight);
EisCnlsMethod cnlsMethodFromString(const QString &value);
EisFitWeight fitWeightFromString(const QString &value);
QStringList cnlsMethodLabels();
QStringList fitWeightLabels();

} // namespace Ms
