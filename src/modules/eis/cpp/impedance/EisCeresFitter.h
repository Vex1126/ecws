#pragma once

#include "EisDataSet.h"
#include "EisEngine.h"

#include <QVariantList>
#include <QVariantMap>
#include <QVector>

namespace Ms {

/** Pure C++ bounded CNLS fitting over EisImpedanceCore circuit models. */
class EisCeresFitter
{
public:
    static bool isAvailable();

    static QVariantMap fit(const EisDataSet &data, const EisFitSettingsDto &settings,
                           QString *errorOut = nullptr);
};

} // namespace Ms
