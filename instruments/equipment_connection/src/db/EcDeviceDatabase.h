#pragma once

#include <QtCore/QString>
#include <memory>

namespace Ms {

class IDatabaseBackend;

class EcDeviceDatabase
{
public:
    EcDeviceDatabase();
    ~EcDeviceDatabase();

    bool open(const QString &dbPath);
    bool initSchema();
    void close();
    bool isOpen() const;
    QString lastError() const;

private:
    bool execSql(const QString &sql);

    std::unique_ptr<IDatabaseBackend> m_backend;
    QString m_lastError;
};

} // namespace Ms

