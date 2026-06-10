#pragma once

#include <QtCore/QObject>

namespace Ms {

class MethodLibraryPlugin : public QObject
{
    Q_OBJECT
public:
    explicit MethodLibraryPlugin(QObject *parent = nullptr);
};

} // namespace Ms
