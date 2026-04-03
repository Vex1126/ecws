#pragma once

#include "db/DatabaseConnectionConfig.h"
#include <QtSql/QSqlDatabase>
#include <QtCore/QString>

namespace Ms {

class IDatabaseBackend
{
public:
    virtual ~IDatabaseBackend() = default;

    virtual bool open(const DatabaseConnectionConfig &config) = 0;
    virtual void close() = 0;
    virtual bool isOpen() const = 0;
    virtual QSqlDatabase database() const = 0;
    virtual QString lastErrorText() const = 0;
    virtual DatabaseKind kind() const = 0;
};

} // namespace Ms

