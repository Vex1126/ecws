#pragma once

#include "EisDataSet.h"
#include "EisEngine.h"

#include <QVariantList>
#include <QVariantMap>
#include <QVector>

namespace Ms {

/**
 * CNLS fitting with Google Ceres Solver.
 * Model impedances via pyimpspec (EisPyimpspecBridge) for arbitrary CDC circuits.
 */
class EisCeresFitter
{
public:
    static bool isAvailable();

    static QVariantMap fit(const EisDataSet &data, const EisFitSettingsDto &settings,
                           QString *errorOut = nullptr);
};

} // namespace Ms
