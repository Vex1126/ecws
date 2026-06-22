#ifndef CONNECTION_STATUS_MODEL_H
#define CONNECTION_STATUS_MODEL_H

#include <QAbstractListModel>
#include <QString>
#include <QTimer>
#include <QList>
#include <QVariantList>
#include <QVariantMap>
#include <QSet>

struct ProcessConfigDef;  // config/ProcessConfigDef.h

/**
 * @brief Daemon 主进程内用于显示 device/primary/data 连接状态的模型
 */
class ConnectionStatusModel : public QAbstractListModel
{
    Q_OBJECT

public:
    struct Item {
        QString name;
        QString status;  // "Connected", "Disconnected"
        QString lastUpdate;
        qint64 pid;  // 进程PID
        double cpuUsage;  // CPU使用率（%）
        double memoryUsageMB;  // 内存使用（MB）
        qint64 runtimeSec; // 运行时长（秒）
        bool uiVisible;   // 界面是否显示（由主控面板开关控制）
        Item(const QString& n = "", const QString& s = "Disconnected", const QString& u = "", 
             qint64 p = 0, double cpu = 0.0, double mem = 0.0, qint64 runtime = 0, bool uiVis = true)
            : name(n), status(s), lastUpdate(u), pid(p), cpuUsage(cpu), memoryUsageMB(mem), runtimeSec(runtime), uiVisible(uiVis) {}
    };

    enum Roles {
        NameRole = Qt::UserRole + 1,
        StatusRole,
        LastUpdateRole,
        PidRole,
        CpuUsageRole,
        MemoryUsageRole,
        RuntimeSecRole,
        UiVisibleRole
    };

    explicit ConnectionStatusModel(QObject *parent = nullptr);

    /// 从 processes.json 进程配置初始化显示项（按 startup_order 排序）
    void setProcessConfigs(const QList<ProcessConfigDef>& configs);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    Q_INVOKABLE bool exportToCsv(const QString& filePath) const;
    Q_INVOKABLE int itemCount() const;
    Q_INVOKABLE QVariantMap itemAt(int row) const;

    Q_INVOKABLE bool isDaemonSelfProcess(const QString& name) const;

    // 汇总属性（供QML使用）
    Q_PROPERTY(double totalCpuUsage READ totalCpuUsage NOTIFY totalCpuUsageChanged)
    Q_PROPERTY(double totalMemoryUsageMB READ totalMemoryUsageMB NOTIFY totalMemoryUsageMBChanged)

    double totalCpuUsage() const { return m_totalCpuUsage; }
    double totalMemoryUsageMB() const { return m_totalMemoryUsageMB; }

signals:
    void totalCpuUsageChanged();
    void totalMemoryUsageMBChanged();

public slots:
    void updateStatus(const QString& processName, const QString& status, const QString& lastUpdate = "");
    void updatePerformance(const QString& processName, qint64 pid, double cpuUsage, double memoryUsageMB);
    void updateSummary();  // 更新汇总数据
    void setUiVisibleForProcess(const QString& processName, bool visible);

private slots:
    void onUpdateTimer();

private:
    int findIndex(const QString& name) const;
    void calculateSummary();  // 计算汇总数据

    QSet<QString> m_daemonSelfNames;
    QList<Item> m_items;
    QTimer* m_updateTimer;
    double m_totalCpuUsage;
    double m_totalMemoryUsageMB;
};

#endif // CONNECTION_STATUS_MODEL_H
