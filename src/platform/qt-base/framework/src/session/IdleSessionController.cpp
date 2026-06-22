#include "IdleSessionController.h"
#include <QGuiApplication>
#include <QEvent>

IdleSessionController::IdleSessionController(QObject* parent)
    : QObject(parent)
{
    m_timer.setSingleShot(true);
    connect(&m_timer, &QTimer::timeout, this, &IdleSessionController::triggered);
    if (QGuiApplication* app = qobject_cast<QGuiApplication*>(QGuiApplication::instance()))
        app->installEventFilter(this);
    schedule();
}

void IdleSessionController::setIdleTimeoutMinutes(int minutes)
{
    minutes = qBound(1, minutes, 24 * 60);
    if (m_minutes == minutes)
        return;
    m_minutes = minutes;
    emit idleTimeoutMinutesChanged();
    schedule();
}

void IdleSessionController::restart()
{
    schedule();
}

void IdleSessionController::schedule()
{
    m_timer.start(qMax(1000, m_minutes * 60 * 1000));
}

void IdleSessionController::bump()
{
    if (m_timer.isActive())
        m_timer.start(qMax(1000, m_minutes * 60 * 1000));
}

bool IdleSessionController::eventFilter(QObject* watched, QEvent* event)
{
    Q_UNUSED(watched);
    switch (event->type()) {
    case QEvent::MouseMove:
    case QEvent::MouseButtonPress:
    case QEvent::MouseButtonRelease:
    case QEvent::Wheel:
    case QEvent::KeyPress:
    case QEvent::KeyRelease:
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
    case QEvent::TouchEnd:
        bump();
        break;
    default:
        break;
    }
    return false;
}
