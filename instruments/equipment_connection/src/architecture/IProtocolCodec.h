#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QList>

namespace Ms {

/**
 * @brief 协议编解码抽象接口（阶段一骨架）
 * 后续可按 workstation 协议版本实现不同 codec。
 */
class IProtocolCodec
{
public:
    virtual ~IProtocolCodec() = default;

    virtual QByteArray encode(const QByteArray &commandPayload) const = 0;
    virtual QList<QByteArray> feed(const QByteArray &streamChunk) = 0;
};

} // namespace Ms
