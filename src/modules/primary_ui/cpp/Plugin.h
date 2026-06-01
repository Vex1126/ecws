#pragma once

#include <QtCore/QObject>

namespace Ms {

class PrimaryUiPlugin : public QObject
{
    Q_OBJECT
public:
    explicit PrimaryUiPlugin(QObject* parent = nullptr);
};

} // namespace Ms

