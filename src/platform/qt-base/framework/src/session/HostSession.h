#ifndef QT_BASE_HOST_SESSION_H
#define QT_BASE_HOST_SESSION_H

#include "qtbase_export.h"
#include <QObject>
#include <QString>

class DatabaseManager;

/**
 * @brief 主壳全局会话：数据路径、项目根与当前打开项目，供各工作台插件只读/同步同一上下文。
 *
 * - dataStoragePath：来自 setting `data_storage.data_path`（与 DataStorageConfig 一致）。
 * - projectsRoot / currentProject*：持久化于 QSettings 组 HostSession；启动时 restorePersistedSelection。
 */
class QT_BASE_EXPORT HostSession : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString projectsRoot READ projectsRoot WRITE setProjectsRoot NOTIFY projectsRootChanged)
    Q_PROPERTY(QString currentProjectId READ currentProjectId NOTIFY currentProjectChanged)
    Q_PROPERTY(QString currentProjectPath READ currentProjectPath NOTIFY currentProjectChanged)
    Q_PROPERTY(QString currentProjectName READ currentProjectName NOTIFY currentProjectChanged)
    Q_PROPERTY(QString dataStoragePath READ dataStoragePath NOTIFY dataStoragePathChanged)
    /// 与 `MsHost/tune/tune_state.json` + TuneCalibStateFile 判定一致（磁盘自动门控）
    Q_PROPERTY(bool tuneQualifiedAuto READ tuneQualifiedAuto NOTIFY tuneCalibGateChanged)
    Q_PROPERTY(bool calibrationValidAuto READ calibrationValidAuto NOTIFY tuneCalibGateChanged)

public:
    explicit HostSession(DatabaseManager *databaseManager, QObject *parent = nullptr);

    QString projectsRoot() const { return m_projectsRoot; }
    QString currentProjectId() const { return m_currentProjectId; }
    QString currentProjectPath() const { return m_currentProjectPath; }
    QString currentProjectName() const { return m_currentProjectName; }
    QString dataStoragePath() const { return m_dataStoragePath; }
    bool tuneQualifiedAuto() const { return m_tuneQualifiedAuto; }
    bool calibrationValidAuto() const { return m_calibrationValidAuto; }

    /// 从数据库刷新 data_storage.data_path（保存设置后调用）。
    Q_INVOKABLE void refreshDataStorageFromDb();

    /// 读 `<data_path>/MsHost/tune/tune_state.json` 刷新 tuneQualifiedAuto / calibrationValidAuto（与采集侧 refreshTuneCalibFromDataRoot 一致）。
    Q_INVOKABLE void refreshTuneCalibGateFromDataPath();

    /// 工作区根目录；写入后持久化。
    void setProjectsRoot(const QString &path);

    /// 当前打开项目（绝对路径须存在）；写入后持久化。
    Q_INVOKABLE void setCurrentProject(const QString &projectId, const QString &absoluteProjectRoot,
                                       const QString &displayName = QString());

    Q_INVOKABLE void clearCurrentProject();

    /// 与 ProjectManagementController 默认一致：AppDataLocation/ms_projects
    Q_INVOKABLE QString defaultProjectsRoot() const;

signals:
    void projectsRootChanged();
    void currentProjectChanged();
    void dataStoragePathChanged();
    void tuneCalibGateChanged();

private:
    void restorePersistedSelection();
    void persistToSettings() const;
    void recomputeTuneCalibGate(const QString &dataRoot);

    DatabaseManager *m_db = nullptr;
    QString m_projectsRoot;
    QString m_currentProjectId;
    QString m_currentProjectPath;
    QString m_currentProjectName;
    QString m_dataStoragePath;
    bool m_tuneQualifiedAuto = false;
    bool m_calibrationValidAuto = false;
};

#endif
