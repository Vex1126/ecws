#pragma once

#include <QtCore/QObject>

namespace Ms {

class ECDataProcessingPlugin : public QObject
{
    Q_OBJECT
public:
    explicit ECDataProcessingPlugin(QObject *parent = nullptr);
};

} // namespace Ms

