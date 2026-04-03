#pragma once

#include "CANFrame.h"
#include <functional>
#include <memory>

namespace Ms {

using DataReceiveCallback = std::function<void(const CANFrame &)>;
using DataSendCallback = std::function<void(const CANFrame &)>;
using LogCallback = std::function<void(const QString &category, const QString &content,
                                       const QString &detail, const QString &severity)>;

/**
 * @brief CAN 设备后端接口
 * 源自 ICP-MS Team-Net-MEF ICANBase
 */
class ICANBackend
{
public:
    virtual ~ICANBackend() = default;

    virtual bool init() = 0;
    virtual void abort() = 0;
    virtual void sendData(const QByteArray &data, uint32_t id = 0) = 0;

    virtual bool isConnected() const = 0;
};

} // namespace Ms
