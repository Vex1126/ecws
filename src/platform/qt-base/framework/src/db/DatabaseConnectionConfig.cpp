#include "DatabaseConnectionConfig.h"
#include <QVariantMap>

DatabaseConnectionConfig DatabaseConnectionConfig::fromSqlite(const QString& filePath, const QString& connectionName)
{
    DatabaseConnectionConfig cfg;
    cfg.kind = DatabaseKind::Sqlite;
    cfg.sqliteFilePath = filePath;
    if (!connectionName.isEmpty())
        cfg.connectionName = connectionName;
    return cfg;
}

DatabaseConnectionConfig DatabaseConnectionConfig::fromVariantMap(DatabaseKind kind, const QVariantMap& options)
{
    DatabaseConnectionConfig cfg;
    cfg.kind = kind;
    if (options.contains(QStringLiteral("connectionName")))
        cfg.connectionName = options.value(QStringLiteral("connectionName")).toString();
    if (cfg.connectionName.isEmpty())
        cfg.connectionName = QStringLiteral("qtbase_connection");

    cfg.sqliteFilePath = options.value(QStringLiteral("filePath")).toString();
    cfg.host = options.value(QStringLiteral("host")).toString();
    cfg.port = options.value(QStringLiteral("port")).toInt();
    cfg.userName = options.value(QStringLiteral("userName")).toString();
    cfg.password = options.value(QStringLiteral("password")).toString();
    cfg.databaseName = options.value(QStringLiteral("databaseName")).toString();
    return cfg;
}
