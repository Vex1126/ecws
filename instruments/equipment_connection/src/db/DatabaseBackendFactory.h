#pragma once

#include "db/DatabaseConnectionConfig.h"
#include <memory>

namespace Ms {

class IDatabaseBackend;

class DatabaseBackendFactory
{
public:
    static std::unique_ptr<IDatabaseBackend> create(DatabaseKind kind);
};

} // namespace Ms

