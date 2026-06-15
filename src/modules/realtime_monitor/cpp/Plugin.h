#pragma once

#include <QtCore/QObject>

namespace Ms {

class RealtimeMonitorPlugin : public QObject
{
    Q_OBJECT
public:
    explicit RealtimeMonitorPlugin(QObject *parent = nullptr);
};

} // namespace Ms
