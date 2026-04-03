#pragma once

#include <QtCore/QObject>

namespace Ms {

class ReportGenerationPlugin : public QObject
{
    Q_OBJECT
public:
    explicit ReportGenerationPlugin(QObject *parent = nullptr);
};

} // namespace Ms
