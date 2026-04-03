#include "db/DatabaseBackendFactory.h"

#include "db/backends/IDatabaseBackend.h"
#include "db/backends/SqliteDatabaseBackend.h"

namespace Ms {

std::unique_ptr<IDatabaseBackend> DatabaseBackendFactory::create(DatabaseKind kind)
{
    switch (kind) {
    case DatabaseKind::Sqlite:
    default:
        return std::make_unique<SqliteDatabaseBackend>();
    }
}

} // namespace Ms

