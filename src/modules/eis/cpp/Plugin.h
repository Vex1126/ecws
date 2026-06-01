#pragma once

#include <QtCore/QObject>

namespace Ms {

class EisPlugin : public QObject
{
    Q_OBJECT
public:
    explicit EisPlugin(QObject* parent = nullptr);
};

} // namespace Ms
