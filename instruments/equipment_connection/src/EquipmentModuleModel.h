#pragma once

#include "IEquipmentPlugin.h"
#include <QtCore/QAbstractListModel>
#include <QtQml/qqmlregistration.h>

namespace Ms {

class CANManager;

/**
 * @brief 已加载设备模块列表（供 QML ListView 使用）
 */
class EquipmentModuleModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
public:
    enum Role {
        PluginIdRole = Qt::UserRole + 1,
        DisplayNameRole,
        QmlModuleUriRole,
        QmlMainComponentRole,
        LiveStatusRole
    };
    Q_ENUM(Role)

    explicit EquipmentModuleModel(QObject *parent = nullptr);

    void setPlugins(const QList<IEquipmentPlugin *> &plugins);
    void clear();
    void setCanMonitor(CANManager *can);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

private:
    QList<IEquipmentPlugin *> m_plugins;
    CANManager *m_canMonitor = nullptr;
};

} // namespace Ms
