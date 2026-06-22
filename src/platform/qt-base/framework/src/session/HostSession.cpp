#include "HostSession.h"

#include "db/DatabaseManager.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSettings>
#include <QStandardPaths>

namespace {

constexpr char kSettingsGroup[] = "HostSession";
constexpr char kKeyProjectsRoot[] = "projectsRoot";
constexpr char kKeyProjectId[] = "currentProjectId";
constexpr char kKeyProjectPath[] = "currentProjectPath";
constexpr char kKeyProjectName[] = "currentProjectName";

/// 与 Ms::TuneCalibStateFile::kDefaultTuneValidHours 一致
constexpr int kTuneValidityHours = 168;

QString defaultDataPathFallback()
{
    return QStringLiteral("D:\\MSData\\RawData");
}

struct ParsedTuneState {
    QDateTime lastTuneQualifiedUtc;
    bool lastQualifiedFlag = false;
    QDateTime calibrationValidUntilUtc;
};

static QDateTime parseIsoUtc(const QString &s)
{
    if (s.isEmpty())
        return {};
    QDateTime dt = QDateTime::fromString(s, Qt::ISODateWithMs);
    if (!dt.isValid())
        dt = QDateTime::fromString(s, Qt::ISODate);
    return dt;
}

static QString tuneStateJsonPath(const QString &dataRoot)
{
    if (dataRoot.trimmed().isEmpty())
        return QString();
    return QDir(QDir(dataRoot).absoluteFilePath(QStringLiteral("MsHost/tune")))
        .absoluteFilePath(QStringLiteral("tune_state.json"));
}

static bool loadTuneState(const QString &dataRoot, ParsedTuneState *out)
{
    if (!out)
        return false;
    *out = ParsedTuneState{};
    const QString path = tuneStateJsonPath(dataRoot);
    if (path.isEmpty())
        return false;
    QFile f(path);
    if (!f.exists() || !f.open(QIODevice::ReadOnly))
        return false;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    if (!doc.isObject())
        return false;
    const QJsonObject o = doc.object();
    out->lastTuneQualifiedUtc = parseIsoUtc(o.value(QStringLiteral("last_tune_qualified_utc")).toString());
    out->lastQualifiedFlag = o.value(QStringLiteral("last_tune_qualified")).toBool(false);
    out->calibrationValidUntilUtc = parseIsoUtc(o.value(QStringLiteral("calibration_valid_until_utc")).toString());
    return true;
}

static bool tuneWithinValidity(const ParsedTuneState &s, const QDateTime &nowUtc)
{
    if (!s.lastTuneQualifiedUtc.isValid())
        return false;
    if (!s.lastQualifiedFlag)
        return false;
    return s.lastTuneQualifiedUtc.secsTo(nowUtc) <= kTuneValidityHours * 3600;
}

static bool calibrationWithinValidity(const ParsedTuneState &s, const QDateTime &nowUtc)
{
    if (!s.calibrationValidUntilUtc.isValid())
        return false;
    return nowUtc <= s.calibrationValidUntilUtc;
}

} // namespace

HostSession::HostSession(DatabaseManager *databaseManager, QObject *parent)
    : QObject(parent)
    , m_db(databaseManager)
{
    refreshDataStorageFromDb();
    restorePersistedSelection();
}

void HostSession::refreshDataStorageFromDb()
{
    QString p;
    if (m_db)
        p = m_db->getSetting(QStringLiteral("data_storage.data_path"));
    if (p.isEmpty())
        p = defaultDataPathFallback();
    const QString clean = QDir::cleanPath(p);
    const bool pathChanged = (clean != m_dataStoragePath);
    if (pathChanged) {
        m_dataStoragePath = clean;
        emit dataStoragePathChanged();
    }
    recomputeTuneCalibGate(m_dataStoragePath);
}

void HostSession::recomputeTuneCalibGate(const QString &dataRoot)
{
    bool tune = false;
    bool calib = false;
    if (!dataRoot.isEmpty()) {
        ParsedTuneState st;
        if (loadTuneState(dataRoot, &st)) {
            const QDateTime nowUtc = QDateTime::currentDateTimeUtc();
            tune = tuneWithinValidity(st, nowUtc);
            calib = calibrationWithinValidity(st, nowUtc);
        }
    }
    if (tune == m_tuneQualifiedAuto && calib == m_calibrationValidAuto)
        return;
    m_tuneQualifiedAuto = tune;
    m_calibrationValidAuto = calib;
    emit tuneCalibGateChanged();
}

void HostSession::refreshTuneCalibGateFromDataPath()
{
    recomputeTuneCalibGate(m_dataStoragePath);
}

QString HostSession::defaultProjectsRoot() const
{
    return QDir(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation))
        .filePath(QStringLiteral("ms_projects"));
}

void HostSession::setProjectsRoot(const QString &path)
{
    const QString clean = QDir::cleanPath(path);
    if (clean.isEmpty())
        return;
    if (clean == m_projectsRoot)
        return;
    m_projectsRoot = clean;
    emit projectsRootChanged();
    persistToSettings();
}

void HostSession::setCurrentProject(const QString &projectId, const QString &absoluteProjectRoot,
                                   const QString &displayName)
{
    const QString cleanPath = QDir::cleanPath(absoluteProjectRoot);
    if (projectId.isEmpty() || cleanPath.isEmpty() || !QFileInfo::exists(cleanPath)) {
        clearCurrentProject();
        return;
    }
    bool changed = false;
    if (m_currentProjectId != projectId) {
        m_currentProjectId = projectId;
        changed = true;
    }
    if (m_currentProjectPath != cleanPath) {
        m_currentProjectPath = cleanPath;
        changed = true;
    }
    const QString name = displayName.isEmpty() ? projectId : displayName;
    if (m_currentProjectName != name) {
        m_currentProjectName = name;
        changed = true;
    }
    if (changed) {
        emit currentProjectChanged();
        persistToSettings();
    }
}

void HostSession::clearCurrentProject()
{
    if (m_currentProjectId.isEmpty() && m_currentProjectPath.isEmpty() && m_currentProjectName.isEmpty())
        return;
    m_currentProjectId.clear();
    m_currentProjectPath.clear();
    m_currentProjectName.clear();
    emit currentProjectChanged();
    persistToSettings();
}

void HostSession::restorePersistedSelection()
{
    QSettings s;
    s.beginGroup(QString::fromUtf8(kSettingsGroup));
    const QString storedRoot = s.value(QString::fromUtf8(kKeyProjectsRoot)).toString();
    const QString projId = s.value(QString::fromUtf8(kKeyProjectId)).toString();
    const QString projPath = s.value(QString::fromUtf8(kKeyProjectPath)).toString();
    const QString projName = s.value(QString::fromUtf8(kKeyProjectName)).toString();
    s.endGroup();

    if (!storedRoot.isEmpty() && QDir(storedRoot).exists()) {
        const QString cleanRoot = QDir::cleanPath(storedRoot);
        if (m_projectsRoot != cleanRoot) {
            m_projectsRoot = cleanRoot;
            emit projectsRootChanged();
        }
    } else if (m_projectsRoot.isEmpty()) {
        m_projectsRoot = defaultProjectsRoot();
        emit projectsRootChanged();
    }

    if (!projPath.isEmpty() && QFileInfo::exists(projPath)) {
        m_currentProjectId = projId;
        m_currentProjectPath = QDir::cleanPath(projPath);
        m_currentProjectName = projName.isEmpty() ? projId : projName;
        emit currentProjectChanged();
    }
}

void HostSession::persistToSettings() const
{
    QSettings s;
    s.beginGroup(QString::fromUtf8(kSettingsGroup));
    s.setValue(QString::fromUtf8(kKeyProjectsRoot), m_projectsRoot);
    s.setValue(QString::fromUtf8(kKeyProjectId), m_currentProjectId);
    s.setValue(QString::fromUtf8(kKeyProjectPath), m_currentProjectPath);
    s.setValue(QString::fromUtf8(kKeyProjectName), m_currentProjectName);
    s.endGroup();
    s.sync();
}
