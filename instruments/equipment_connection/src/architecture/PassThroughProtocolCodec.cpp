#include "PassThroughProtocolCodec.h"

namespace Ms {

QByteArray PassThroughProtocolCodec::encode(const QByteArray &commandPayload) const
{
    return commandPayload;
}

QList<QByteArray> PassThroughProtocolCodec::feed(const QByteArray &streamChunk)
{
    if (streamChunk.isEmpty())
        return {};
    return {streamChunk};
}

} // namespace Ms
