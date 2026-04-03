#pragma once

#include <QtCore/QObject>

namespace Ms {

class ECGraphPlugin : public QObject
{
    Q_OBJECT
public:
    explicit ECGraphPlugin(QObject *parent = nullptr);
};

} // namespace Ms

