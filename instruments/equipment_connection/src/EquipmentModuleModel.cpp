#include "EquipmentModuleModel.h"
#include "can/CANFrame.h"
#include "can/CANManager.h"

namespace Ms {

EquipmentModuleModel::EquipmentModuleModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

void EquipmentModuleModel::setPlugins(const QList<IEquipmentPlugin *> &plugins)
{
    beginResetModel();
    m_plugins = plugins;
    endResetModel();
}

void EquipmentModuleModel::clear()
{
    beginResetModel();
    m_plugins.clear();
    endResetModel();
}

void EquipmentModuleModel::setCanMonitor(CANManager *can)
{
    if (m_canMonitor == can)
        return;
    if (m_canMonitor)
        disconnect(m_canMonitor, nullptr, this, nullptr);
    m_canMonitor = can;
    if (!m_canMonitor)
        return;
    connect(m_canMonitor, &CANManager::trafficStatsChanged, this, [this] {
        const int n = rowCount();
        if (n > 0)
            emit dataChanged(index(0), index(n - 1), { LiveStatusRole });
    });
    connect(m_canMonitor, &CANManager::connectionChanged, this, [this] {
        const int n = rowCount();
        if (n > 0)
            emit dataChanged(index(0), index(n - 1), { LiveStatusRole });
    });
    connect(m_canMonitor, &CANManager::frameReceived, this, [this](const CANFrame &) {
        const int n = rowCount();
        if (n > 0)
            emit dataChanged(index(0), index(n - 1), { LiveStatusRole });
    });
}

int EquipmentModuleModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;
    return m_plugins.size();
}

QVariant EquipmentModuleModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_plugins.size())
        return {};

    IEquipmentPlugin *p = m_plugins.at(index.row());
    switch (role) {
    case Qt::DisplayRole:
    case DisplayNameRole:
        return p->displayName();
    case PluginIdRole:
        return p->pluginId();
    case QmlModuleUriRole:
        return p->qmlModuleUri();
    case QmlMainComponentRole:
        return p->qmlMainComponent();
    case LiveStatusRole:
        return p->liveStatusSummary();
    default:
        return {};
    }
}

QHash<int, QByteArray> EquipmentModuleModel::roleNames() const
{
    return {
        { PluginIdRole, "pluginId" },
        { DisplayNameRole, "displayName" },
        { QmlModuleUriRole, "qmlModuleUri" },
        { QmlMainComponentRole, "qmlMainComponent" },
        { LiveStatusRole, "liveStatus" }
    };
}

} // namespace Ms
