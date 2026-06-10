#pragma once

#include <QtCore/QObject>

namespace Ms {

class GlobalSettingPlugin : public QObject
{
    Q_OBJECT
public:
    explicit GlobalSettingPlugin(QObject *parent = nullptr);
};

} // namespace Ms
