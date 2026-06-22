#include "DataStoragePathChecker.h"
#include "db/DatabaseManager.h"
#include "LoggerDll.h"

#include <QtCore/QDir>
#include <QtCore/QTemporaryFile>

DataStoragePathChecker::DataStoragePathChecker(DatabaseManager *db, QObject *parent)
    : QObject(parent)
    , m_db(db)
{
}

void DataStoragePathChecker::refresh()
{
    m_pathOk = false;
    m_message.clear();
    m_resolvedPath.clear();

    if (!m_db) {
        m_message = QStringLiteral("DatabaseManager not set");
        emit checkResultChanged();
        return;
    }

    const QString raw = m_db->getSetting(QStringLiteral("data_storage.data_path")).trimmed();
    if (raw.isEmpty()) {
        m_message = QStringLiteral("data_storage.data_path is empty");
        Logger_WarnM("system", "data_storage", "%s", qPrintable(m_message));
        emit checkResultChanged();
        return;
    }

    m_resolvedPath = QDir::fromNativeSeparators(raw);

    QDir d(m_resolvedPath);
    if (!d.exists()) {
        if (!d.mkpath(QStringLiteral("."))) {
            m_message = QStringLiteral("Cannot create directory: %1").arg(m_resolvedPath);
            Logger_WarnM("system", "data_storage", "%s", qPrintable(m_message));
            emit checkResultChanged();
            return;
        }
    }

    QTemporaryFile probe(QDir(m_resolvedPath).absoluteFilePath(QStringLiteral("._ms_datapath_probe_XXXXXX")));
    if (!probe.open()) {
        m_message = QStringLiteral("Directory not writable: %1").arg(m_resolvedPath);
        Logger_WarnM("system", "data_storage", "%s", qPrintable(m_message));
        emit checkResultChanged();
        return;
    }

    m_pathOk = true;
    m_message = QStringLiteral("OK");
    Logger_InfoM("system", "data_storage", "data path OK: %s", qPrintable(m_resolvedPath));
    emit checkResultChanged();
}
