#ifndef QT_BASE_DATABASE_CONNECTION_CONFIG_H
#define QT_BASE_DATABASE_CONNECTION_CONFIG_H

#include <QString>
#include <QVariantMap>

/**
 * @brief 数据库种类枚举（便于 connectDatabase / 工厂扩展）
 * MySql、PostgreSql 为预留值，需在 DatabaseBackendFactory 中接入具体 IDatabaseBackend 实现。
 */
enum class DatabaseKind {
    Sqlite = 0,
    MySql = 1,
    PostgreSql = 2,
};

/**
 * @brief 连接参数，供 IDatabaseBackend::open 使用
 */
struct DatabaseConnectionConfig {
    DatabaseKind kind = DatabaseKind::Sqlite;
    /// QSqlDatabase 连接名，需进程唯一
    QString connectionName = QStringLiteral("qtbase_connection");

    // SQLite
    QString sqliteFilePath;

    // MySQL / PostgreSQL
    QString host;
    int port = 0;
    QString userName;
    QString password;
    QString databaseName;

    static DatabaseConnectionConfig fromSqlite(const QString& filePath, const QString& connectionName = QString());
    static DatabaseConnectionConfig fromVariantMap(DatabaseKind kind, const QVariantMap& options);
};

#endif // QT_BASE_DATABASE_CONNECTION_CONFIG_H
