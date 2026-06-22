#ifndef QT_BASE_IDATABASE_BACKEND_H
#define QT_BASE_IDATABASE_BACKEND_H

#include "db/DatabaseConnectionConfig.h"
#include <QSqlDatabase>
#include <QString>

/**
 * @brief 数据库访问抽象：连接生命周期 + 暴露 QSqlDatabase 供上层统一用 QSqlQuery
 */
class IDatabaseBackend
{
public:
    virtual ~IDatabaseBackend() = default;

    virtual bool open(const DatabaseConnectionConfig& config) = 0;
    virtual void close() = 0;
    virtual bool isOpen() const = 0;
    virtual QSqlDatabase database() const = 0;
    virtual QString lastErrorText() const = 0;
    virtual DatabaseKind kind() const = 0;
};

#endif // QT_BASE_IDATABASE_BACKEND_H
