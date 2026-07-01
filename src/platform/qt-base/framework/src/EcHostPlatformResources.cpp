#include "EcHostPlatformResources.h"

extern int qInitResources_icons();

namespace ec_host {

void registerPlatformResources()
{
    qInitResources_icons();
}

} // namespace ec_host
