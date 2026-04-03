#include "db/backends/SqliteDatabaseBackend.h"

#include <QtSql/QSqlError>

namespace Ms {

SqliteDatabaseBackend::~SqliteDatabaseBackend()
{
    close();
}

bool SqliteDatabaseBackend::open(const DatabaseConnectionConfig &config)
{
    m_lastError.clear();
    if (config.kind != DatabaseKind::Sqlite) {
        m_lastError = QStringLiteral("SqliteDatabaseBackend: wrong database kind");
        return false;
    }

    if (m_db.isValid() && m_db.isOpen())
        return true;

    const QString conn = config.connectionName;
    if (QSqlDatabase::contains(conn)) {
        m_db = QSqlDatabase::database(conn);
        if (m_db.isOpen())
            return true;
        QSqlDatabase::removeDatabase(conn);
    }

    m_db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), conn);
    m_db.setDatabaseName(config.sqliteFilePath);
    if (!m_db.open()) {
        m_lastError = m_db.lastError().text();
        const QString dead = m_db.connectionName();
        m_db = QSqlDatabase();
        if (!dead.isEmpty())
            QSqlDatabase::removeDatabase(dead);
        return false;
    }
    return true;
}

void SqliteDatabaseBackend::close()
{
    if (!m_db.isValid())
        return;
    const QString conn = m_db.connectionName();
    m_db.close();
    m_db = QSqlDatabase();
    if (!conn.isEmpty())
        QSqlDatabase::removeDatabase(conn);
}

bool SqliteDatabaseBackend::isOpen() const
{
    return m_db.isValid() && m_db.isOpen();
}

QSqlDatabase SqliteDatabaseBackend::database() const
{
    return m_db;
}

QString SqliteDatabaseBackend::lastErrorText() const
{
    return m_lastError;
}

DatabaseKind SqliteDatabaseBackend::kind() const
{
    return DatabaseKind::Sqlite;
}

} // namespace Ms

