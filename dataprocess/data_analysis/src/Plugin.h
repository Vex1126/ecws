#pragma once

#include <QtCore/QObject>

namespace Ms {

class DataAnalysisPlugin : public QObject
{
    Q_OBJECT
public:
    explicit DataAnalysisPlugin(QObject *parent = nullptr);
};

} // namespace Ms
