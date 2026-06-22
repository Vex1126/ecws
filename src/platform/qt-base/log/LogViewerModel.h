#ifndef LOGVIEWERMODEL_H
#define LOGVIEWERMODEL_H

#include <QAbstractListModel>
#include <QQmlParserStatus>
#include <QDateTime>
#include <QFileSystemWatcher>
#include <QHash>
#include <QString>
#include <QTimer>
#include <QVector>

#include <QtQml/qqmlregistration.h>

struct LogRecord {
    QDateTime timestamp;
    QString threadId;
    QString userId;
    QString level;
    QString module;
    QString message;
};

/**
 * 读 qt-log 落盘的 .log：解析 [时间][线程][用户][级别][模块] 消息（兼容旧版无模块行），
 * 内存过滤、分页；支持 QFileSystemWatcher 与定时器 + 增量 tail。
 */
class LogViewerModel : public QAbstractListModel, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QString logDirectory READ logDirectory WRITE setLogDirectory NOTIFY logDirectoryChanged)
    Q_PROPERTY(QString filterLevel READ filterLevel WRITE setFilterLevel NOTIFY filterLevelChanged)
    Q_PROPERTY(QString filterModule READ filterModule WRITE setFilterModule NOTIFY filterModuleChanged)
    Q_PROPERTY(QString filterUser READ filterUser WRITE setFilterUser NOTIFY filterUserChanged)
    Q_PROPERTY(QString filterDateStart READ filterDateStart WRITE setFilterDateStart NOTIFY filterDateStartChanged)
    Q_PROPERTY(QString filterDateEnd READ filterDateEnd WRITE setFilterDateEnd NOTIFY filterDateEndChanged)
    Q_PROPERTY(QString searchText READ searchText WRITE setSearchText NOTIFY searchTextChanged)

    Q_PROPERTY(int pageSize READ pageSize WRITE setPageSize NOTIFY pageSizeChanged)
    Q_PROPERTY(int pageIndex READ pageIndex WRITE setPageIndex NOTIFY pageIndexChanged)
    Q_PROPERTY(int totalFilteredCount READ totalFilteredCount NOTIFY filteredDataChanged)
    Q_PROPERTY(int pageCount READ pageCount NOTIFY filteredDataChanged)

    Q_PROPERTY(int countFatalError READ countFatalError NOTIFY filteredDataChanged)
    Q_PROPERTY(int countWarn READ countWarn NOTIFY filteredDataChanged)
    Q_PROPERTY(int countInfo READ countInfo NOTIFY filteredDataChanged)
    Q_PROPERTY(int countDebugTrace READ countDebugTrace NOTIFY filteredDataChanged)

    Q_PROPERTY(bool watchEnabled READ watchEnabled WRITE setWatchEnabled NOTIFY watchEnabledChanged)
    Q_PROPERTY(int pollIntervalMs READ pollIntervalMs WRITE setPollIntervalMs NOTIFY pollIntervalChanged)

public:
    void classBegin() override;
    void componentComplete() override;

    enum LogRoles {
        TimestampRole = Qt::UserRole + 1,
        TimestampDisplayRole,
        ThreadIdRole,
        UserIdRole,
        LevelRole,
        ModuleRole,
        MessageRole,
        LevelKeyRole
    };

    explicit LogViewerModel(QObject* parent = nullptr);
    ~LogViewerModel() override;

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString logDirectory() const { return m_logDirectory; }
    void setLogDirectory(const QString& path);

    QString filterLevel() const { return m_filterLevel; }
    void setFilterLevel(const QString& v);

    QString filterModule() const { return m_filterModule; }
    void setFilterModule(const QString& v);

    QString filterUser() const { return m_filterUser; }
    void setFilterUser(const QString& v);

    QString filterDateStart() const { return m_filterDateStart; }
    void setFilterDateStart(const QString& v);

    QString filterDateEnd() const { return m_filterDateEnd; }
    void setFilterDateEnd(const QString& v);

    QString searchText() const { return m_searchText; }
    void setSearchText(const QString& v);

    int pageSize() const { return m_pageSize; }
    void setPageSize(int v);

    int pageIndex() const { return m_pageIndex; }
    void setPageIndex(int v);

    int totalFilteredCount() const { return m_filtered.size(); }
    int pageCount() const;

    int countFatalError() const { return m_countFatalError; }
    int countWarn() const { return m_countWarn; }
    int countInfo() const { return m_countInfo; }
    int countDebugTrace() const { return m_countDebugTrace; }

    bool watchEnabled() const { return m_watchEnabled; }
    void setWatchEnabled(bool v);

    int pollIntervalMs() const { return m_pollIntervalMs; }
    void setPollIntervalMs(int v);

    Q_INVOKABLE void refresh();
    Q_INVOKABLE bool exportFilteredToFile(const QString& filePath) const;

signals:
    void logDirectoryChanged();
    void filterLevelChanged();
    void filterModuleChanged();
    void filterUserChanged();
    void filterDateStartChanged();
    void filterDateEndChanged();
    void searchTextChanged();
    void pageSizeChanged();
    void pageIndexChanged();
    void filteredDataChanged();
    void watchEnabledChanged();
    void pollIntervalChanged();
    void loadError(const QString& message);

private slots:
    void onDirectoryChanged(const QString& path);
    void onPollTimer();

private:
    void fullRescan();
    void readTailIncremental();
    void rebuildFiltered();
    void recomputeStats();
    void updateWatchers();
    QString resolveLogRoot() const;
    bool passesDateFilters(const LogRecord& r) const;
    bool recordEligibleForStorage(const LogRecord& r) const;
    bool passesFilters(const LogRecord& r) const;
    static QString levelKeyForUi(const QString& level);
    static QString formatTimestampDisplay(const QDateTime& dt);

    QString m_logDirectory;
    QString m_filterLevel{QStringLiteral("ALL")};
    QString m_filterModule;
    QString m_filterUser;
    QString m_filterDateStart;
    QString m_filterDateEnd;
    QString m_searchText;

    int m_pageSize{20};
    int m_pageIndex{0};

    QVector<LogRecord> m_allRecords;
    QVector<LogRecord> m_filtered;

    QHash<QString, qint64> m_tailOffsets;
    QHash<QString, QByteArray> m_lineCarry;

    int m_countFatalError{0};
    int m_countWarn{0};
    int m_countInfo{0};
    int m_countDebugTrace{0};

    QFileSystemWatcher* m_watcher{nullptr};
    QTimer* m_pollTimer{nullptr};
    bool m_watchEnabled{true};
    int m_pollIntervalMs{3000};
};

#endif
