#ifndef EC_HOST_FUNC_KEY_MAP_H
#define EC_HOST_FUNC_KEY_MAP_H

#include <QString>

namespace ec_host {

/// Maps ec-host menu.json functionKey (nav.*) to L1 IUserPermissionService category/permKey.
bool funcKeyToL1Permission(const QString& funcKey, QString* categoryOut, QString* permKeyOut);

} // namespace ec_host

#endif
