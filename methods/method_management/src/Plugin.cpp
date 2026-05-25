#include "Plugin.h"
#include "db/MethodManagementDatabase.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtCore/QLoggingCategory>

namespace Ms {

Q_LOGGING_CATEGORY(mmDbLog, "method.management.db")

MethodManagementPlugin::MethodManagementPlugin(QObject *parent)
    : QObject(parent)
{
    m_db = std::make_unique<MethodManagementDatabase>();
    initDatabase();
}

MethodManagementPlugin::~MethodManagementPlugin() = default;

QVariantList MethodManagementPlugin::methodList() const
{
    return m_db ? m_db->loadMethodList() : QVariantList();
}

QVariantList MethodManagementPlugin::methodParams(int methodId) const
{
    return m_db ? m_db->loadMethodParams(methodId) : QVariantList();
}

QVariantMap MethodManagementPlugin::validateConfig(int methodId, const QVariantMap &inputValues) const
{
    if (!m_db)
        return QVariantMap{{QStringLiteral("ok"), false}, {QStringLiteral("errors"), QVariantList{QVariantMap{{QStringLiteral("message"), QStringLiteral("数据库未初始化")}}}}};
    return m_db->validateMethodConfig(methodId, inputValues);
}

QVariantMap MethodManagementPlugin::generateMethodParams(int methodId, const QVariantMap &inputValues) const
{
    if (!m_db) {
        return QVariantMap{{QStringLiteral("ok"), false},
                           {QStringLiteral("errors"),
                            QVariantList{QVariantMap{{QStringLiteral("message"), QStringLiteral("数据库未初始化")}}}}};
    }
    return m_db->generateMethodParams(methodId, inputValues);
}

bool MethodManagementPlugin::initDatabase()
{
    if (!m_db)
        return false;

    const QString dbDir = QDir(QCoreApplication::applicationDirPath()).absoluteFilePath(QStringLiteral("db"));
    QDir dir;
    if (!dir.exists(dbDir) && !dir.mkpath(dbDir)) {
        qCWarning(mmDbLog) << "Create db dir failed:" << dbDir;
        return false;
    }

    const QString dbPath = QDir(dbDir).absoluteFilePath(QStringLiteral("method_management.db"));
    if (!m_db->open(dbPath)) {
        qCWarning(mmDbLog) << "Open database failed:" << m_db->lastError();
        return false;
    }
    if (!m_db->initSchema()) {
        qCWarning(mmDbLog) << "Init schema failed:" << m_db->lastError();
        return false;
    }
    qCInfo(mmDbLog) << "Method management db ready:" << dbPath;
    return true;
}

} // namespace Ms

