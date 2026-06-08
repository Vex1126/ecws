#pragma once

#include <QtCore/QProcessEnvironment>

namespace Ms {

/** True when circuit preview/parameters must use built-in C++ Z(ω) (no pyimpspec). */
inline bool preferCppImpedancePath()
{
#if defined(MS_EIS_FORCE_CPP_IMPEDANCE)
    return true;
#else
    return qEnvironmentVariableIntValue("EC_EIS_FORCE_CPP_IMPEDANCE") != 0
           || qEnvironmentVariableIntValue("EC_EIS_SKIP_PYIMPSPEC") != 0;
#endif
}

} // namespace Ms
