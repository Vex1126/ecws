#pragma once

#include "IDatabaseBackend.h"

namespace Ms {

class SqliteDatabaseBackend final : public IDatabaseBackend
{
public:
    SqliteDatabaseBackend() = default;
    ~SqliteDatabaseBackend() override;

    bool open(const DatabaseConnectionConfig &config) override;
    void close() override;
    bool isOpen() const override;
    QSqlDatabase database() const override;
    QString lastErrorText() const override;
    DatabaseKind kind() const override;

private:
    QSqlDatabase m_db;
    QString m_lastError;
};

} // namespace Ms

