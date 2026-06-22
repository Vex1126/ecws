#pragma once

#include "qtbase_export.h"
#include <QtCore/QObject>
#include <QtCore/QString>

class DatabaseManager;

/**
 * @brief 校验 data_storage.data_path 可创建/可写；供启动、实验流入口与设置页提示。
 */
class QT_BASE_EXPORT DataStoragePathChecker : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool pathOk READ pathOk NOTIFY checkResultChanged)
    Q_PROPERTY(QString message READ message NOTIFY checkResultChanged)
    Q_PROPERTY(QString resolvedPath READ resolvedPath NOTIFY checkResultChanged)

public:
    explicit DataStoragePathChecker(DatabaseManager *db, QObject *parent = nullptr);

    bool pathOk() const { return m_pathOk; }
    QString message() const { return m_message; }
    QString resolvedPath() const { return m_resolvedPath; }

    /// 从 DatabaseManager 读取 data_storage.data_path 并校验（写系统日志）
    Q_INVOKABLE void refresh();

signals:
    void checkResultChanged();

private:
    DatabaseManager *m_db = nullptr;
    bool m_pathOk = false;
    QString m_message;
    QString m_resolvedPath;
};
