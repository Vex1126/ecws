#include "ConnectionStatusModel.h"
#include "config/ProcessConfigDef.h"
#include "config/ProcessConfigMapping.h"
#include <QDateTime>
#include <QFile>
#include <QTimer>
#include <QTextStream>
#include <QStringConverter>

ConnectionStatusModel::ConnectionStatusModel(QObject *parent)
    : QAbstractListModel(parent)
    , m_updateTimer(new QTimer(this))
    , m_totalCpuUsage(0.0)
    , m_totalMemoryUsageMB(0.0)
{
    // 初始为空，由 setProcessConfigs 从 JSON 加载后填充
    // 设置定时器每秒更新汇总
    m_updateTimer->setInterval(1000);
    connect(m_updateTimer, &QTimer::timeout, this, &ConnectionStatusModel::onUpdateTimer);
    m_updateTimer->start();
}

int ConnectionStatusModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid()) return 0;
    return m_items.size();
}

QVariant ConnectionStatusModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || index.row() >= m_items.size())
        return QVariant();
    const Item& item = m_items.at(index.row());
    switch (role) {
    case NameRole: return item.name;
    case StatusRole: return item.status;
    case LastUpdateRole: return item.lastUpdate;
    case PidRole: return item.pid;
    case CpuUsageRole: return item.cpuUsage;
    case MemoryUsageRole: return item.memoryUsageMB;
    case RuntimeSecRole: return item.runtimeSec;
    case UiVisibleRole: return item.uiVisible;
    default: return QVariant();
    }
}

QHash<int, QByteArray> ConnectionStatusModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[NameRole] = "name";
    roles[StatusRole] = "status";
    roles[LastUpdateRole] = "lastUpdate";
    roles[PidRole] = "pid";
    roles[CpuUsageRole] = "cpuUsage";
    roles[MemoryUsageRole] = "memoryUsageMB";
    roles[RuntimeSecRole] = "runtimeSec";
    roles[UiVisibleRole] = "uiVisible";
    return roles;
}

bool ConnectionStatusModel::exportToCsv(const QString& filePath) const
{
    QFile f(filePath);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text))
        return false;
    static const char bom[] = { '\xef', '\xbb', '\xbf' };
    f.write(bom, 3);
    QTextStream ts(&f);
    ts.setEncoding(QStringConverter::Utf8);
    ts << "进程名称,状态,PID,CPU(%),内存(MB),运行时长(秒),更新时间,界面可见\n";
    for (const auto& item : m_items) {
        ts << "\"" << item.name << "\","
           << "\"" << item.status << "\","
           << item.pid << ","
           << QString::number(item.cpuUsage, 'f', 2) << ","
           << QString::number(item.memoryUsageMB, 'f', 2) << ","
           << item.runtimeSec << ","
           << "\"" << item.lastUpdate << "\","
           << (item.uiVisible ? "Y" : "N")
           << "\n";
    }
    ts << "\n总CPU(%)," << QString::number(m_totalCpuUsage, 'f', 2) << "\n";
    ts << "总内存(MB)," << QString::number(m_totalMemoryUsageMB, 'f', 2) << "\n";
    return true;
}

int ConnectionStatusModel::itemCount() const
{
    return m_items.size();
}

QVariantMap ConnectionStatusModel::itemAt(int row) const
{
    QVariantMap m;
    if (row < 0 || row >= m_items.size())
        return m;
    const auto& item = m_items.at(row);
    m.insert(QStringLiteral("name"), item.name);
    m.insert(QStringLiteral("status"), item.status);
    m.insert(QStringLiteral("lastUpdate"), item.lastUpdate);
    m.insert(QStringLiteral("pid"), item.pid);
    m.insert(QStringLiteral("cpuUsage"), item.cpuUsage);
    m.insert(QStringLiteral("memoryUsageMB"), item.memoryUsageMB);
    m.insert(QStringLiteral("runtimeSec"), item.runtimeSec);
    m.insert(QStringLiteral("uiVisible"), item.uiVisible);
    return m;
}

void ConnectionStatusModel::setUiVisibleForProcess(const QString& processName, bool visible)
{
    int i = findIndex(processName);
    if (i < 0)
        return;
    if (m_items[i].uiVisible == visible)
        return;
    m_items[i].uiVisible = visible;
    QModelIndex idx = createIndex(i, 0);
    emit dataChanged(idx, idx, {UiVisibleRole});
}

void ConnectionStatusModel::updateStatus(const QString& processName, const QString& status, const QString& lastUpdate)
{
    int i = findIndex(processName);
    if (i < 0) {
        // 添加新进程
        beginInsertRows(QModelIndex(), m_items.size(), m_items.size());
        QString t = lastUpdate.isEmpty() ? QDateTime::currentDateTime().toString("hh:mm:ss") : lastUpdate;
        m_items << Item(processName, status, t);
        endInsertRows();
        return;
    }
    QString t = lastUpdate.isEmpty() ? QDateTime::currentDateTime().toString("hh:mm:ss") : lastUpdate;
    const bool wasConnected = (m_items[i].status == QLatin1String("Connected"));
    m_items[i].status = status;
    m_items[i].lastUpdate = t;
    if (!wasConnected && status == QLatin1String("Connected")) {
        m_items[i].runtimeSec = 0;
    }
    QModelIndex idx = createIndex(i, 0);
    emit dataChanged(idx, idx, {StatusRole, LastUpdateRole, RuntimeSecRole});
}

void ConnectionStatusModel::updatePerformance(const QString& processName, qint64 pid, double cpuUsage, double memoryUsageMB)
{
    int i = findIndex(processName);
    if (i < 0) return;
    
    // 更新PID和性能数据（即使CPU为0也更新，避免显示null）
    bool changed = false;
    if (m_items[i].pid != pid) {
        m_items[i].pid = pid;
        changed = true;
    }
    // 始终更新CPU和内存数据，即使为0（0是有效值，表示没有使用）
    m_items[i].cpuUsage = cpuUsage;
    m_items[i].memoryUsageMB = memoryUsageMB;
    changed = true;
    
    if (changed) {
        QModelIndex idx = createIndex(i, 0);
        emit dataChanged(idx, idx, {PidRole, CpuUsageRole, MemoryUsageRole});
        // 性能数据更新后立即更新汇总
        calculateSummary();
    }
}

int ConnectionStatusModel::findIndex(const QString& name) const
{
    for (int i = 0; i < m_items.size(); ++i) {
        if (m_items.at(i).name == name) return i;
    }
    return -1;
}

void ConnectionStatusModel::calculateSummary()
{
    double totalCpu = 0.0;
    double totalMemory = 0.0;
    
    // 汇总所有已连接进程的CPU和内存
    for (const Item& item : m_items) {
        if (item.status == "Connected" && item.cpuUsage >= 0) {
            totalCpu += item.cpuUsage;
        }
        if (item.status == "Connected" && item.memoryUsageMB > 0) {
            totalMemory += item.memoryUsageMB;
        }
    }
    
    // 更新汇总值并发出信号
    if (m_totalCpuUsage != totalCpu) {
        m_totalCpuUsage = totalCpu;
        emit totalCpuUsageChanged();
    }
    if (m_totalMemoryUsageMB != totalMemory) {
        m_totalMemoryUsageMB = totalMemory;
        emit totalMemoryUsageMBChanged();
    }
}

void ConnectionStatusModel::setProcessConfigs(const QList<ProcessConfigDef>& configs)
{
    beginResetModel();
    m_items.clear();
    m_daemonSelfNames.clear();
    for (const ProcessConfigDef& pc : configs) {
        m_items << Item(pc.name, "Disconnected");
        if (isDaemonSelfProcessConfig(pc))
            m_daemonSelfNames.insert(pc.name);
    }
    endResetModel();
}

bool ConnectionStatusModel::isDaemonSelfProcess(const QString& name) const
{
    return m_daemonSelfNames.contains(name);
}

void ConnectionStatusModel::onUpdateTimer()
{
    bool changed = false;
    for (int i = 0; i < m_items.size(); ++i) {
        if (m_items[i].status == QLatin1String("Connected")) {
            ++m_items[i].runtimeSec;
            const QModelIndex idx = createIndex(i, 0);
            emit dataChanged(idx, idx, {RuntimeSecRole});
            changed = true;
        }
    }
    if (changed) {
        // no-op: dataChanged already emitted per row
    }
    calculateSummary();
}

void ConnectionStatusModel::updateSummary()
{
    calculateSummary();
}
