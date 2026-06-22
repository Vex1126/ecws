#include "TimeUtils.h"
#include <QDateTime>
#include <QElapsedTimer>

uint64_t TimeUtils::currentTimeMs()
{
    return QDateTime::currentMSecsSinceEpoch();
}

uint64_t TimeUtils::monotonicTimeMs()
{
    // Qt没有直接的单调时间API，使用QElapsedTimer
    static QElapsedTimer timer;
    if (!timer.isValid()) {
        timer.start();
    }
    return static_cast<uint64_t>(timer.elapsed());
}

QString TimeUtils::formatTimestamp(uint64_t timestampMs)
{
    QDateTime dt = QDateTime::fromMSecsSinceEpoch(static_cast<qint64>(timestampMs));
    return dt.toString("yyyy-MM-dd hh:mm:ss.zzz");
}

int64_t TimeUtils::timeDiff(uint64_t startMs, uint64_t endMs)
{
    return static_cast<int64_t>(endMs) - static_cast<int64_t>(startMs);
}
