#ifndef SUSPECT_STATE_H
#define SUSPECT_STATE_H

#include <QState>
#include <QTimer>
#include <QString>
#include "supervisor/SupervisorContext.h"
#include "fsm/Events.h"

class SupervisorContext;

/**
 * @brief 心跳异常观察态
 * 观察进程是否恢复，或需要进入恢复状态
 */
class SuspectState : public QState
{
    Q_OBJECT

public:
    explicit SuspectState(SupervisorContext* context, QState* parent = nullptr);

signals:
    void heartbeatRecovered();
    void recoveryNeeded(const QString& processName);
    void processRestartRequested(const QString& processName);

protected:
    void onEntry(QEvent* event) override;
    void onExit(QEvent* event) override;
    bool event(QEvent* event) override;

private slots:
    void onHeartbeatReceived(const QString& processName);
    void onObservationTimeout();

private:
    SupervisorContext* m_context;
    QTimer* m_observationTimer;
    QString m_suspectProcessName;
    uint32_t m_observationCount;
};

#endif // SUSPECT_STATE_H
