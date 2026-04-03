#pragma once

#include "IProtocolCodec.h"

namespace Ms {

/**
 * @brief 默认协议占位实现（透传/无状态）
 */
class PassThroughProtocolCodec final : public IProtocolCodec
{
public:
    QByteArray encode(const QByteArray &commandPayload) const override;
    QList<QByteArray> feed(const QByteArray &streamChunk) override;
};

} // namespace Ms
