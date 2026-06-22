#ifndef ACTIVE_STATE_H
#define ACTIVE_STATE_H

#include <QState>
#include <QString>
#include <QHash>
#include "supervisor/SupervisorContext.h"
#include "fsm/Events.h"

class SupervisorContext;

/**
 * @brief 正常监管状态
 * 监控进程健康状态，处理心跳
 */
class ActiveState : public QState
{
    Q_OBJECT

public:
    explicit ActiveState(SupervisorContext* context, QState* parent = nullptr);

signals:
    void heartbeatTimeout(const QString& processName);
    void processStartRequested(const QString& processName);
    void processStopRequested(const QString& processName);
    void processRestartRequested(const QString& processName);

protected:
    void onEntry(QEvent* event) override;
    void onExit(QEvent* event) override;
    bool event(QEvent* event) override;

private slots:
    void onHeartbeatReceived(const QString& processName);
    void onHeartbeatTimeout(const QString& processName);
    void onProcessExited(const QString& processName, int exitCode, QProcess::ExitStatus exitStatus);

private:
    SupervisorContext* m_context;
    QHash<QString, int> m_crashBurstCount;
    QHash<QString, qint64> m_crashBurstStartMs;
};

#endif // ACTIVE_STATE_H
