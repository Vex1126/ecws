#include "LogViewerModel.h"

#include "LoggerDll.h"

#include <algorithm>

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QtGlobal>
#include <QFile>
#include <QTextStream>
#include <QStringConverter>
#include <QDate>

namespace {

bool parseLogLine(const QString& raw, LogRecord& out)
{
    const QString line = raw.trimmed();
    static const QRegularExpression reCurrent(
        QStringLiteral(R"(^\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\s+(.*)$)"));
    static const QRegularExpression reNew(
        QStringLiteral(R"(^\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\s+(.*)$)"));
    static const QRegularExpression reOld(
        QStringLiteral(R"(^\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\[([^\]]*)\]\s+(.*)$)"));

    auto m = reCurrent.match(line);
    if (m.hasMatch()) {
        out.timestamp = QDateTime::fromString(m.captured(1), QStringLiteral("yyyy-MM-dd HH:mm:ss.zzz"));
        if (!out.timestamp.isValid())
            out.timestamp = QDateTime::fromString(m.captured(1), QStringLiteral("yyyy-MM-dd HH:mm:ss"));
        out.threadId = m.captured(3);
        out.userId = m.captured(4);
        out.level = m.captured(5);
        out.module = m.captured(6);
        out.message = m.captured(7);
        return out.timestamp.isValid();
    }

    m = reNew.match(line);
    if (m.hasMatch()) {
        out.timestamp = QDateTime::fromString(m.captured(1), QStringLiteral("yyyy-MM-dd HH:mm:ss.zzz"));
        if (!out.timestamp.isValid())
            out.timestamp = QDateTime::fromString(m.captured(1), QStringLiteral("yyyy-MM-dd HH:mm:ss"));
        out.threadId = m.captured(2);
        out.userId = m.captured(3);
        out.level = m.captured(4);
        out.module = m.captured(5);
        out.message = m.captured(6);
        return out.timestamp.isValid();
    }

    m = reOld.match(line);
    if (m.hasMatch()) {
        out.timestamp = QDateTime::fromString(m.captured(1), QStringLiteral("yyyy-MM-dd HH:mm:ss.zzz"));
        if (!out.timestamp.isValid())
            out.timestamp = QDateTime::fromString(m.captured(1), QStringLiteral("yyyy-MM-dd HH:mm:ss"));
        out.threadId = m.captured(2);
        out.userId = m.captured(3);
        out.level = m.captured(4);
        out.module = QStringLiteral("-");
        out.message = m.captured(5);
        return out.timestamp.isValid();
    }
    return false;
}

} // namespace

LogViewerModel::LogViewerModel(QObject* parent)
    : QAbstractListModel(parent)
    , m_watcher(new QFileSystemWatcher(this))
    , m_pollTimer(new QTimer(this))
{
    const QString today = QDate::currentDate().toString(QStringLiteral("yyyy-MM-dd"));
    m_filterDateStart = today;
    m_filterDateEnd = today;

    m_pollTimer->setSingleShot(false);
    connect(m_watcher, &QFileSystemWatcher::directoryChanged, this, &LogViewerModel::onDirectoryChanged);
    connect(m_pollTimer, &QTimer::timeout, this, &LogViewerModel::onPollTimer);
}

void LogViewerModel::classBegin() {}

void LogViewerModel::componentComplete()
{
    /* QAbstractListModel in ListView: Qt Quick may moveToThread(model); external QObject parent triggers the warning. */
    setParent(nullptr);
}

LogViewerModel::~LogViewerModel() = default;

void LogViewerModel::setLogDirectory(const QString& path)
{
    if (m_logDirectory == path)
        return;
    m_logDirectory = path;
    updateWatchers();
    emit logDirectoryChanged();
    refresh();
}

void LogViewerModel::setFilterLevel(const QString& v)
{
    if (m_filterLevel == v)
        return;
    m_filterLevel = v.isEmpty() ? QStringLiteral("ALL") : v;
    emit filterLevelChanged();
    rebuildFiltered();
}

void LogViewerModel::setFilterModule(const QString& v)
{
    if (m_filterModule == v)
        return;
    m_filterModule = v;
    emit filterModuleChanged();
    rebuildFiltered();
}

void LogViewerModel::setFilterUser(const QString& v)
{
    if (m_filterUser == v)
        return;
    m_filterUser = v;
    emit filterUserChanged();
    rebuildFiltered();
}

void LogViewerModel::setFilterDateStart(const QString& v)
{
    if (m_filterDateStart == v)
        return;
    m_filterDateStart = v;
    emit filterDateStartChanged();
    /* 日期范围决定磁盘扫描是否截断到区间内，须重新 fullRescan */
    refresh();
}

void LogViewerModel::setFilterDateEnd(const QString& v)
{
    if (m_filterDateEnd == v)
        return;
    m_filterDateEnd = v;
    emit filterDateEndChanged();
    refresh();
}

void LogViewerModel::setSearchText(const QString& v)
{
    if (m_searchText == v)
        return;
    m_searchText = v;
    emit searchTextChanged();
    rebuildFiltered();
}

void LogViewerModel::setPageSize(int v)
{
    v = qBound(1, v, 500);
    if (m_pageSize == v)
        return;
    m_pageSize = v;
    emit pageSizeChanged();
    beginResetModel();
    endResetModel();
    emit filteredDataChanged();
}

void LogViewerModel::setPageIndex(int v)
{
    const int maxPage = qMax(0, pageCount() - 1);
    v = qBound(0, v, maxPage);
    if (m_pageIndex == v)
        return;
    m_pageIndex = v;
    emit pageIndexChanged();
    beginResetModel();
    endResetModel();
}

void LogViewerModel::setWatchEnabled(bool v)
{
    if (m_watchEnabled == v)
        return;
    m_watchEnabled = v;
    updateWatchers();
    emit watchEnabledChanged();
}

void LogViewerModel::setPollIntervalMs(int v)
{
    v = qMax(0, v);
    if (m_pollIntervalMs == v)
        return;
    m_pollIntervalMs = v;
    if (m_pollTimer->isActive())
        m_pollTimer->stop();
    if (m_pollIntervalMs > 0 && m_watchEnabled) {
        m_pollTimer->setInterval(m_pollIntervalMs);
        m_pollTimer->start();
    }
    emit pollIntervalChanged();
}

int LogViewerModel::pageCount() const
{
    if (m_filtered.isEmpty())
        return 1;
    return (m_filtered.size() + m_pageSize - 1) / m_pageSize;
}

QHash<int, QByteArray> LogViewerModel::roleNames() const
{
    return {
        {TimestampRole, "timestamp"},
        {TimestampDisplayRole, "timestampDisplay"},
        {ThreadIdRole, "threadId"},
        {UserIdRole, "userId"},
        {LevelRole, "level"},
        {ModuleRole, "module"},
        {MessageRole, "message"},
        {LevelKeyRole, "levelKey"},
    };
}

int LogViewerModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid())
        return 0;
    const int start = m_pageIndex * m_pageSize;
    if (start >= m_filtered.size())
        return 0;
    return qMin(m_pageSize, m_filtered.size() - start);
}

QVariant LogViewerModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid())
        return {};
    const int i = m_pageIndex * m_pageSize + index.row();
    if (i < 0 || i >= m_filtered.size())
        return {};
    const LogRecord& r = m_filtered.at(i);

    switch (role) {
    case TimestampRole:
        return r.timestamp;
    case TimestampDisplayRole:
        return formatTimestampDisplay(r.timestamp);
    case ThreadIdRole:
        return r.threadId;
    case UserIdRole:
        return r.userId;
    case LevelRole:
        return r.level;
    case ModuleRole:
        return r.module;
    case MessageRole:
        return r.message;
    case LevelKeyRole:
        return levelKeyForUi(r.level);
    default:
        return {};
    }
}

QString LogViewerModel::formatTimestampDisplay(const QDateTime& dt)
{
    if (!dt.isValid())
        return QString();
    return dt.toString(QStringLiteral("yyyy MM dd HH:mm:ss"));
}

QString LogViewerModel::levelKeyForUi(const QString& level)
{
    const QString u = level.toUpper();
    if (u == QStringLiteral("FATAL") || u == QStringLiteral("ERROR"))
        return QStringLiteral("error");
    if (u == QStringLiteral("WARN"))
        return QStringLiteral("warn");
    if (u == QStringLiteral("INFO"))
        return QStringLiteral("info");
    if (u == QStringLiteral("DEBUG") || u == QStringLiteral("TRACE"))
        return QStringLiteral("debug");
    return QStringLiteral("info");
}

bool LogViewerModel::passesDateFilters(const LogRecord& r) const
{
    if (!m_filterDateStart.trimmed().isEmpty()) {
        const QDate d = QDate::fromString(m_filterDateStart.trimmed(), QStringLiteral("yyyy-MM-dd"));
        if (d.isValid() && r.timestamp.date() < d)
            return false;
    }
    if (!m_filterDateEnd.trimmed().isEmpty()) {
        const QDate d = QDate::fromString(m_filterDateEnd.trimmed(), QStringLiteral("yyyy-MM-dd"));
        if (d.isValid() && r.timestamp.date() > d)
            return false;
    }
    return true;
}

bool LogViewerModel::recordEligibleForStorage(const LogRecord& r) const
{
    /* 未设置任何日期：保留完整历史（内存占满，慎用）；任一日期非空：仅载入该区间内的行 */
    if (m_filterDateStart.trimmed().isEmpty() && m_filterDateEnd.trimmed().isEmpty())
        return true;
    return passesDateFilters(r);
}

bool LogViewerModel::passesFilters(const LogRecord& r) const
{
    if (m_filterLevel != QStringLiteral("ALL")) {
        if (r.level.toUpper() != m_filterLevel.toUpper())
            return false;
    }
    if (!m_filterModule.trimmed().isEmpty()) {
        if (!r.module.contains(m_filterModule, Qt::CaseInsensitive))
            return false;
    }
    if (!m_filterUser.trimmed().isEmpty()) {
        if (!r.userId.contains(m_filterUser, Qt::CaseInsensitive))
            return false;
    }
    if (!passesDateFilters(r))
        return false;
    if (!m_searchText.trimmed().isEmpty()) {
        const QString s = m_searchText.trimmed();
        if (!r.message.contains(s, Qt::CaseInsensitive) && !r.module.contains(s, Qt::CaseInsensitive))
            return false;
    }
    return true;
}

void LogViewerModel::recomputeStats()
{
    m_countFatalError = 0;
    m_countWarn = 0;
    m_countInfo = 0;
    m_countDebugTrace = 0;
    for (const LogRecord& r : m_filtered) {
        const QString u = r.level.toUpper();
        if (u == QStringLiteral("FATAL") || u == QStringLiteral("ERROR"))
            ++m_countFatalError;
        else if (u == QStringLiteral("WARN"))
            ++m_countWarn;
        else if (u == QStringLiteral("INFO"))
            ++m_countInfo;
        else if (u == QStringLiteral("DEBUG") || u == QStringLiteral("TRACE"))
            ++m_countDebugTrace;
    }
}

void LogViewerModel::rebuildFiltered()
{
    const int prevPage = m_pageIndex;
    beginResetModel();
    m_filtered.clear();
    for (const LogRecord& r : m_allRecords) {
        if (passesFilters(r))
            m_filtered.append(r);
    }
    std::sort(m_filtered.begin(), m_filtered.end(), [](const LogRecord& a, const LogRecord& b) {
        return a.timestamp > b.timestamp;
    });
    recomputeStats();
    if (m_pageIndex >= pageCount())
        m_pageIndex = qMax(0, pageCount() - 1);
    endResetModel();
    emit filteredDataChanged();
    if (prevPage != m_pageIndex)
        emit pageIndexChanged();
}

QString LogViewerModel::resolveLogRoot() const
{
    if (!m_logDirectory.isEmpty()) {
        const QString configured = QDir::fromNativeSeparators(m_logDirectory.trimmed());
        if (!configured.isEmpty() && QDir(configured).exists())
            return configured;
    }
    char buf[4096];
    if (Logger_GetLogDirectory(buf, sizeof(buf)) == LOGGER_OK && buf[0] != '\0') {
        const QString runtimeDir = QDir::fromNativeSeparators(QString::fromUtf8(buf).trimmed());
        if (!runtimeDir.isEmpty() && QDir(runtimeDir).exists())
            return runtimeDir;
    }
    if (QCoreApplication::instance()) {
        const QString appLogs = QCoreApplication::applicationDirPath() + QStringLiteral("/logs");
        if (QDir(appLogs).exists())
            return appLogs;
    }
    return QString();
}

void LogViewerModel::fullRescan()
{
    m_allRecords.clear();
    m_tailOffsets.clear();
    m_lineCarry.clear();

    QString dirPath = resolveLogRoot();

    QDir dir(dirPath);
    if (!dir.exists()) {
        emit loadError(tr("日志目录不存在: %1").arg(dirPath));
        rebuildFiltered();
        return;
    }

    const QFileInfoList files = dir.entryInfoList(QStringList() << QStringLiteral("*.log"),
        QDir::Files, QDir::Time | QDir::Reversed);

    const QString ds = m_filterDateStart.trimmed();
    const QString de = m_filterDateEnd.trimmed();
    const bool singleDayPrefixSkip = !ds.isEmpty() && ds == de;
    const QString lineDayPrefix = singleDayPrefixSkip ? (QStringLiteral("[") + ds) : QString();

    for (const QFileInfo& fi : files) {
        QFile f(fi.absoluteFilePath());
        if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
            continue;
        while (!f.atEnd()) {
            const QByteArray lineBytes = f.readLine();
            QString line = QString::fromUtf8(lineBytes);
            if (line.endsWith(QLatin1Char('\n')))
                line.chop(1);
            if (line.endsWith(QLatin1Char('\r')))
                line.chop(1);
            if (singleDayPrefixSkip && !line.startsWith(lineDayPrefix))
                continue;
            LogRecord rec;
            if (!parseLogLine(line, rec))
                continue;
            if (!recordEligibleForStorage(rec))
                continue;
            m_allRecords.append(rec);
        }
        m_tailOffsets[fi.absoluteFilePath()] = fi.size();
    }

    rebuildFiltered();
}

void LogViewerModel::readTailIncremental()
{
    QString dirPath = resolveLogRoot();

    QDir dir(dirPath);
    if (!dir.exists())
        return;

    const QFileInfoList files = dir.entryInfoList(QStringList() << QStringLiteral("*.log"),
        QDir::Files, QDir::Time);

    bool appended = false;

    for (const QFileInfo& fi : files) {
        const QString path = fi.absoluteFilePath();
        const qint64 sz = fi.size();
        qint64 off = m_tailOffsets.value(path, -1);

        if (off < 0) {
            QFile f(path);
            if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
                continue;
            while (!f.atEnd()) {
                const QByteArray lineBytes = f.readLine();
                QString line = QString::fromUtf8(lineBytes);
                if (line.endsWith(QLatin1Char('\n')))
                    line.chop(1);
                if (line.endsWith(QLatin1Char('\r')))
                    line.chop(1);
                LogRecord rec;
                if (parseLogLine(line, rec) && recordEligibleForStorage(rec)) {
                    m_allRecords.append(rec);
                    appended = true;
                }
            }
            m_tailOffsets[path] = sz;
            m_lineCarry.remove(path);
            continue;
        }

        if (sz < off) {
            fullRescan();
            return;
        }
        if (sz == off)
            continue;

        QFile f(path);
        if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
            continue;
        f.seek(off);
        QByteArray chunk = f.read(sz - off);
        m_tailOffsets[path] = sz;

        QByteArray carry = m_lineCarry.value(path);
        carry.append(chunk);
        int pos = 0;
        while (true) {
            int nl = carry.indexOf('\n', pos);
            if (nl < 0)
                break;
            QByteArray lineBytes = carry.mid(pos, nl - pos);
            pos = nl + 1;
            QString line = QString::fromUtf8(lineBytes);
            if (line.endsWith(QLatin1Char('\r')))
                line.chop(1);
            LogRecord rec;
            if (parseLogLine(line, rec) && recordEligibleForStorage(rec)) {
                m_allRecords.append(rec);
                appended = true;
            }
        }
        m_lineCarry[path] = carry.mid(pos);
    }

    if (appended)
        rebuildFiltered();
}

void LogViewerModel::updateWatchers()
{
    m_watcher->removePaths(m_watcher->directories());
    if (!m_watchEnabled) {
        m_pollTimer->stop();
        return;
    }
    QString dirPath = resolveLogRoot();
    QDir d(dirPath);
    if (d.exists())
        m_watcher->addPath(d.absolutePath());

    if (m_pollIntervalMs > 0) {
        m_pollTimer->setInterval(m_pollIntervalMs);
        if (!m_pollTimer->isActive())
            m_pollTimer->start();
    } else {
        m_pollTimer->stop();
    }
}

void LogViewerModel::onDirectoryChanged(const QString&)
{
    readTailIncremental();
}

void LogViewerModel::onPollTimer()
{
    readTailIncremental();
}

void LogViewerModel::refresh()
{
    fullRescan();
}

bool LogViewerModel::exportFilteredToFile(const QString& filePath) const
{
    QFile f(filePath);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    QTextStream out(&f);
    out.setEncoding(QStringConverter::Utf8);
    out << "\uFEFF";
    out << QStringLiteral("timestamp\tthread\tuser\tlevel\tmodule\tmessage\n");
    for (const LogRecord& r : m_filtered) {
        out << formatTimestampDisplay(r.timestamp) << QLatin1Char('\t') << r.threadId << QLatin1Char('\t') << r.userId << QLatin1Char('\t')
            << r.level << QLatin1Char('\t') << r.module << QLatin1Char('\t') << r.message << QLatin1Char('\n');
    }
    return true;
}
