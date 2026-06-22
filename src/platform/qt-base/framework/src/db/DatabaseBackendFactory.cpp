#include "DatabaseBackendFactory.h"
#include "backends/SqliteDatabaseBackend.h"

std::unique_ptr<IDatabaseBackend> createDatabaseBackend(DatabaseKind kind)
{
    switch (kind) {
    case DatabaseKind::Sqlite:
        return std::make_unique<SqliteDatabaseBackend>();
    case DatabaseKind::MySql:
    case DatabaseKind::PostgreSql:
        // 预留：实现 IDatabaseBackend 的具体类并在本 switch 中返回即可
        return nullptr;
    default:
        break;
    }
    return nullptr;
}
