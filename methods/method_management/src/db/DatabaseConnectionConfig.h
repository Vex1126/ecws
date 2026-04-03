#pragma once

#include <QtCore/QString>

namespace Ms {

enum class DatabaseKind {
    Sqlite = 0
};

struct DatabaseConnectionConfig {
    DatabaseKind kind = DatabaseKind::Sqlite;
    QString connectionName;
    QString sqliteFilePath;
};

} // namespace Ms

