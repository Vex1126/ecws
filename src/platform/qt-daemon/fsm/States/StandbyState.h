#ifndef STANDBY_STATE_H
#define STANDBY_STATE_H

#include <QState>
#include <QTimer>
#include "supervisor/SupervisorContext.h"

class SupervisorContext;

/**
 * @brief 主备模式下的 standby 态（slave daemon）
 * 等待 master daemon 失效后接管
 */
class StandbyState : public QState
{
    Q_OBJECT

public:
    explicit StandbyState(SupervisorContext* context, QState* parent = nullptr);

signals:
    void promoted();

protected:
    void onEntry(QEvent* event) override;
    void onExit(QEvent* event) override;

private slots:
    void checkMasterDaemon();

private:
    SupervisorContext* m_context;
    QTimer* m_checkTimer;
};

#endif // STANDBY_STATE_H
