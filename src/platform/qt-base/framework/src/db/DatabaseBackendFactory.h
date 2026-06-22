#ifndef QT_BASE_DATABASE_BACKEND_FACTORY_H
#define QT_BASE_DATABASE_BACKEND_FACTORY_H

#include "DatabaseConnectionConfig.h"
#include "backends/IDatabaseBackend.h"
#include <memory>

/// 当前仅构造 Sqlite；其它 DatabaseKind 在实现新后端后于此处补全。
std::unique_ptr<IDatabaseBackend> createDatabaseBackend(DatabaseKind kind);

#endif // QT_BASE_DATABASE_BACKEND_FACTORY_H
