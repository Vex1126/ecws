#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QObject>
#include <QtCore/QString>

namespace Ms {

/**
 * @brief 业务服务抽象接口（阶段一骨架）
 * 对 UI 暴露稳定业务命令入口，隐藏传输/协议细节。
 */
class IDeviceService : public QObject
{
    Q_OBJECT
public:
    explicit IDeviceService(QObject *parent = nullptr)
        : QObject(parent)
    {
    }
    ~IDeviceService() override = default;

    virtual QString send(const QByteArray &commandPayload, int timeoutMs = 2000, int retry = 0) = 0;
    virtual void cancel(const QString &requestId) = 0;

signals:
    void responseArrived(const QString &requestId, const QByteArray &payload);
    void requestFailed(const QString &requestId, const QString &error);
};

} // namespace Ms
