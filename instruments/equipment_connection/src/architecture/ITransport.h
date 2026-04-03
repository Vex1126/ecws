#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QObject>
#include <QtCore/QString>
#include <cstdint>

namespace Ms {

/**
 * @brief 传输层抽象接口（阶段一骨架）
 * 屏蔽底层通道差异（TCP/串口/USB/CAN）。
 */
class ITransport : public QObject
{
    Q_OBJECT
public:
    explicit ITransport(QObject *parent = nullptr)
        : QObject(parent)
    {
    }
    ~ITransport() override = default;

    virtual bool open() = 0;
    virtual void close() = 0;
    virtual bool isOpen() const = 0;
    /// TCP 异步连接中或 TCP 服务端已 listen 等待网关时，勿再次 open()，否则会 dispose 正在建立的会话
    virtual bool hasPendingOpen() const { return false; }
    virtual void write(const QByteArray &payload, uint32_t frameId = 0) = 0;

signals:
    void readyRead(const QByteArray &payload);
    void stateChanged(bool opened);
    void errorOccurred(const QString &message);
};

} // namespace Ms
