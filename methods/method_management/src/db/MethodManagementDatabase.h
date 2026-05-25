#pragma once

#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <memory>

namespace Ms {

class IDatabaseBackend;

class MethodManagementDatabase
{
public:
    MethodManagementDatabase();
    ~MethodManagementDatabase();

    bool open(const QString &dbPath);
    bool initSchema();
    void close();
    bool isOpen() const;
    QString lastError() const;
    QVariantList loadMethodList() const;
    QVariantList loadMethodParams(int methodId) const;
    QVariantMap validateMethodConfig(int methodId, const QVariantMap &inputValues) const;
    QVariantMap generateMethodParams(int methodId, const QVariantMap &inputValues) const;

private:
    bool execSql(const QString &sql);
    bool seedDemoData();
    static QVariant toTypedValue(const QString &dataType, const QVariant &raw);
    static bool isEmptyValue(const QVariant &v);
    QVariantList validateByMethodParam(int methodId, const QVariantMap &inputValues) const;
    QVariantList validateByRules(int methodId, const QVariantMap &inputValues) const;

    std::unique_ptr<IDatabaseBackend> m_backend;
    QString m_lastError;
};

} // namespace Ms

