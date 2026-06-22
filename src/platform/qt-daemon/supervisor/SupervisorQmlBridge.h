#ifndef SUPERVISOR_QML_BRIDGE_H
#define SUPERVISOR_QML_BRIDGE_H

#include <QObject>
#include <QString>

class Supervisor;

/**
 * Thin QObject exposed to ConnectionStatus QML. Must have no QObject parent:
 * Qt Quick may change thread affinity for context properties; parenting to the
 * engine or Supervisor triggers QObject::moveToThread: Cannot move objects with a parent.
 */
class SupervisorQmlBridge : public QObject {
    Q_OBJECT
    Supervisor *m_supervisor = nullptr;

public:
    explicit SupervisorQmlBridge(Supervisor *supervisor, QObject *parent = nullptr);

    Q_INVOKABLE bool isShuttingDown() const;
    Q_INVOKABLE void shutdownAllProcesses();
    Q_INVOKABLE void restartProcessByName(const QString &processName);
    Q_INVOKABLE void startProcessByName(const QString &processName);
    Q_INVOKABLE void stopProcessByName(const QString &processName);
    Q_INVOKABLE void setProcessUiVisible(const QString &processName, bool visible);
    Q_INVOKABLE QString pollProcessLog(const QString &processName);
};

#endif
