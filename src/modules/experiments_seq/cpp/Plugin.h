#pragma once

#include <QtCore/QObject>

namespace Ms {

class ExperimentsSeqPlugin : public QObject
{
    Q_OBJECT
public:
    explicit ExperimentsSeqPlugin(QObject *parent = nullptr);
};

} // namespace Ms
