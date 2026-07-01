#ifndef EC_HOST_PLATFORM_RESOURCES_H
#define EC_HOST_PLATFORM_RESOURCES_H

#include "qtbase_export.h"

namespace ec_host {

/// Register Qt resources required by Bentchtop.Pages (qrc:/icons/*).
QT_BASE_EXPORT void registerPlatformResources();

} // namespace ec_host

#endif
