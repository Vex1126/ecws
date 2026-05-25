#pragma once

#include <QtCore/QObject>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <memory>

namespace Ms {

class MethodManagementDatabase;

class MethodManagementPlugin : public QObject
{
    Q_OBJECT
    QML_ELEMENT
public:
    explicit MethodManagementPlugin(QObject *parent = nullptr);
    ~MethodManagementPlugin() override;
    Q_INVOKABLE QVariantList methodList() const;
    Q_INVOKABLE QVariantList methodParams(int methodId) const;
    Q_INVOKABLE QVariantMap validateConfig(int methodId, const QVariantMap &inputValues) const;
    Q_INVOKABLE QVariantMap generateMethodParams(int methodId, const QVariantMap &inputValues) const;

private:
    bool initDatabase();

    std::unique_ptr<MethodManagementDatabase> m_db;
};

} // namespace Ms

