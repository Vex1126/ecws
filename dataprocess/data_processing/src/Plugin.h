#pragma once

#include <QtCore/QObject>

namespace Ms {

class DataProcessingPlugin : public QObject
{
    Q_OBJECT
public:
    explicit DataProcessingPlugin(QObject *parent = nullptr);
};

} // namespace Ms
