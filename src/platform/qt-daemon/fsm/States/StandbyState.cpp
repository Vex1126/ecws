#include "StandbyState.h"
#include "supervisor/SupervisorContext.h"
#include "utils/ProcessLock.h"
#include "LoggerDll.h"

StandbyState::StandbyState(SupervisorContext* context, QState* parent)
    : QState(parent)
    , m_context(context)
    , m_checkTimer(new QTimer(this))
{
    setObjectName("StandbyState");
    m_checkTimer->setSingleShot(false);
    m_checkTimer->setInterval(2000); // 每2秒检查一次
    connect(m_checkTimer, &QTimer::timeout, this, &StandbyState::checkMasterDaemon);
}

void StandbyState::onEntry(QEvent* event)
{
    QState::onEntry(event);
    Logger_InfoM("system", "StandbyState", "Entering StandbyState - Running as slave daemon");
    m_checkTimer->start();
}

void StandbyState::onExit(QEvent* event)
{
    QState::onExit(event);
    m_checkTimer->stop();
    Logger_InfoM("system", "StandbyState", "Exiting StandbyState");
}

void StandbyState::checkMasterDaemon()
{
    // 检查是否可以获取文件锁（master daemon 可能已崩溃）
    // 这里需要访问ProcessLock，但应该通过Supervisor来检查
    // 简化实现：如果 context 表明已晋升为 master，则提升
    if (m_context->isMasterDaemon()) {
        Logger_InfoM("system", "StandbyState", "Promoted to master daemon");
        m_checkTimer->stop();
        emit promoted();
    }
}
