#ifndef QT_BASE_SQLITE_DATABASE_BACKEND_H
#define QT_BASE_SQLITE_DATABASE_BACKEND_H

#include "IDatabaseBackend.h"

class SqliteDatabaseBackend final : public IDatabaseBackend
{
public:
    SqliteDatabaseBackend() = default;
    ~SqliteDatabaseBackend() override;

    bool open(const DatabaseConnectionConfig& config) override;
    void close() override;
    bool isOpen() const override;
    QSqlDatabase database() const override;
    QString lastErrorText() const override;
    DatabaseKind kind() const override;

private:
    QSqlDatabase m_db;
    QString m_lastError;
};

#endif // QT_BASE_SQLITE_DATABASE_BACKEND_H
