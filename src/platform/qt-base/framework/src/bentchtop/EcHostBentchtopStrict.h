#ifndef EC_HOST_BENTCHTOP_STRICT_H
#define EC_HOST_BENTCHTOP_STRICT_H

#include "qtbase_export.h"
#include <QString>

class BentchtopShellServices;
class DatabaseManager;

namespace ec_host::bentchtop {

struct PrimaryRuntimeBootstrapResult {
    bool ok = false;
    QString errorMessage;
};

/// Bentchtop 构建：初始化 L1 服务、注入 DatabaseManager、打开仅用于 overlay 白名单键的 qtbase.db。
/// 任一步失败则 ok=false（启动应 fail-fast）。
/// appDir：可执行文件目录；安装包内会据此解析 config/seed/platform.db 与可写 AppData 运行时。
QT_BASE_EXPORT PrimaryRuntimeBootstrapResult bootstrapPrimaryRuntime(BentchtopShellServices& services,
                                                      DatabaseManager& databaseManager,
                                                      const QString& appDir,
                                                      const QString& overlayDbPath);

QT_BASE_EXPORT QString resolveOverlayDbPath(const QString& appDir);

} // namespace ec_host::bentchtop

#endif
