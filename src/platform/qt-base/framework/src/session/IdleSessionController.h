#ifndef QT_BASE_IDLE_SESSION_CONTROLLER_H
#define QT_BASE_IDLE_SESSION_CONTROLLER_H

#include "qtbase_export.h"
#include <QObject>
#include <QTimer>

class QT_BASE_EXPORT IdleSessionController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int idleTimeoutMinutes READ idleTimeoutMinutes WRITE setIdleTimeoutMinutes NOTIFY idleTimeoutMinutesChanged)

public:
    explicit IdleSessionController(QObject* parent = nullptr);

    int idleTimeoutMinutes() const { return m_minutes; }
    void setIdleTimeoutMinutes(int minutes);

    Q_INVOKABLE void restart();

signals:
    void idleTimeoutMinutesChanged();
    void triggered();

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    void schedule();
    void bump();

    QTimer m_timer;
    int m_minutes = 10;
};

#endif
