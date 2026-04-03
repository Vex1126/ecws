#pragma once

#include <QtCore/QObject>

namespace Ms {

class AlgorithmManagementPlugin : public QObject
{
    Q_OBJECT
public:
    explicit AlgorithmManagementPlugin(QObject *parent = nullptr);
};

} // namespace Ms
