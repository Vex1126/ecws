#include "SuspectState.h"
#include "supervisor/SupervisorContext.h"
#include "recovery/RecoveryPlanner.h"
#include "fsm/Events.h"
#include "LoggerDll.h"
#include <cstdio>
#include <exception>

SuspectState::SuspectState(SupervisorContext* context, QState* parent)
    : QState(parent)
    , m_context(context)
    , m_observationTimer(new QTimer(this))
    , m_observationCount(0)
{
    setObjectName("SuspectState");
    m_observationTimer->setSingleShot(false);
    m_observationTimer->setInterval(2000);
    connect(m_observationTimer, &QTimer::timeout, this, &SuspectState::onObservationTimeout);
}

void SuspectState::onEntry(QEvent* event)
{
    try {
        fprintf(stderr, "[DAEMON] SuspectState::onEntry entry\n");
        fflush(stderr);

        if (m_context && m_context->isShuttingDown()) {
            fprintf(stderr, "[DAEMON] SuspectState::onEntry shutting down, ignoring entry\n");
            fflush(stderr);
            return;
        }

        QState::onEntry(event);

        if (event && event->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatTimeout)) {
            HeartbeatTimeoutEvent* hbEvent = static_cast<HeartbeatTimeoutEvent*>(event);
            if (hbEvent) {
                m_suspectProcessName = hbEvent->processName;
                fprintf(stderr, "[DAEMON] SuspectState::onEntry processName=%s\n", m_suspectProcessName.toLocal8Bit().constData());
                fflush(stderr);
            }
        } else if (m_suspectProcessName.isEmpty() && m_context && m_context->registry()) {
            fprintf(stderr, "[DAEMON] SuspectState::onEntry event type mismatch, type=%d\n", event ? static_cast<int>(event->type()) : -1);
            fflush(stderr);
        }

        if (!m_context) {
            fprintf(stderr, "[DAEMON] SuspectState::onEntry m_context is null!\n");
            fflush(stderr);
            return;
        }

        Logger_WarnM("system", "SuspectState", "Entering SuspectState for process: %s", qPrintable(m_suspectProcessName));
        m_observationCount = 0;

        if (!m_observationTimer) {
            fprintf(stderr, "[DAEMON] SuspectState::onEntry m_observationTimer is null!\n");
            fflush(stderr);
            return;
        }

        m_observationTimer->start();
        fprintf(stderr, "[DAEMON] SuspectState::onEntry done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] SuspectState::onEntry exception: %s\n", e.what());
        fflush(stderr);
    } catch (...) {
        fprintf(stderr, "[DAEMON] SuspectState::onEntry unknown exception\n");
        fflush(stderr);
    }
}

bool SuspectState::event(QEvent* event)
{
    try {
        if (m_context && m_context->isShuttingDown()) {
            return true;
        }

        if (event && event->type() == static_cast<QEvent::Type>(SupervisorEvent::HeartbeatTimeout)) {
            HeartbeatTimeoutEvent* hbEvent = static_cast<HeartbeatTimeoutEvent*>(event);
            if (hbEvent) {
                m_suspectProcessName = hbEvent->processName;
            }
            return true;
        }
        return QState::event(event);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] SuspectState::event exception: %s\n", e.what());
        fflush(stderr);
        return false;
    } catch (...) {
        fprintf(stderr, "[DAEMON] SuspectState::event unknown exception\n");
        fflush(stderr);
        return false;
    }
}

void SuspectState::onExit(QEvent* event)
{
    QState::onExit(event);
    if (m_observationTimer) {
        m_observationTimer->stop();
    }
    Logger_InfoM("system", "SuspectState", "Exiting SuspectState");
}

void SuspectState::onHeartbeatReceived(const QString& processName)
{
    if (processName == m_suspectProcessName) {
        Logger_DebugM("system", "SuspectState", "Heartbeat recovered for process: %s", qPrintable(m_suspectProcessName));

        if (!m_suspectProcessName.isEmpty() && m_context) {
            try {
                RecoveryPlanner* planner = new RecoveryPlanner(m_context, this);
                planner->resetRestartCount(m_suspectProcessName);
                planner->clearCooldown(m_suspectProcessName);
                planner->deleteLater();
            } catch (const std::exception& e) {
                Logger_WarnM("system", "SuspectState", "Exception resetting restart count/clearing cooldown: %s", e.what());
            } catch (...) {
                Logger_WarnM("system", "SuspectState", "Unknown exception resetting restart count/clearing cooldown");
            }
        }

        m_observationTimer->stop();
        emit heartbeatRecovered();
    }
}

void SuspectState::onObservationTimeout()
{
    try {
        fprintf(stderr, "[DAEMON] SuspectState::onObservationTimeout entry\n");
        fflush(stderr);

        if (!m_context) {
            fprintf(stderr, "[DAEMON] SuspectState::onObservationTimeout m_context is null!\n");
            fflush(stderr);
            return;
        }

        if (m_context->isShuttingDown()) {
            fprintf(stderr, "[DAEMON] SuspectState::onObservationTimeout shutting down, stopping observation\n");
            fflush(stderr);
            if (m_observationTimer) {
                m_observationTimer->stop();
            }
            return;
        }

        m_observationCount++;
        uint32_t maxObservations = m_context->config().heartbeat().maxMissedCount;

        if (m_observationCount >= maxObservations) {
            Logger_WarnM("system", "SuspectState", "Process %s still suspect after %u observations, triggering recovery",
                qPrintable(m_suspectProcessName), static_cast<unsigned>(m_observationCount));
            if (m_observationTimer) {
                m_observationTimer->stop();
            }
            emit recoveryNeeded(m_suspectProcessName);
        } else {
            Logger_DebugM("system", "SuspectState", "Observing process %s (%u/%u)",
                qPrintable(m_suspectProcessName), static_cast<unsigned>(m_observationCount), static_cast<unsigned>(maxObservations));
        }

        fprintf(stderr, "[DAEMON] SuspectState::onObservationTimeout done\n");
        fflush(stderr);
    } catch (const std::exception& e) {
        fprintf(stderr, "[DAEMON] SuspectState::onObservationTimeout exception: %s\n", e.what());
        fflush(stderr);
    } catch (...) {
        fprintf(stderr, "[DAEMON] SuspectState::onObservationTimeout unknown exception\n");
        fflush(stderr);
    }
}
