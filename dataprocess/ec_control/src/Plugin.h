#pragma once

#include <QtCore/QObject>

namespace Ms {

class ECControlPlugin : public QObject
{
    Q_OBJECT
public:
    explicit ECControlPlugin(QObject *parent = nullptr);
};

} // namespace Ms

