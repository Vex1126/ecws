#include "SupervisorContext.h"

SupervisorContext::SupervisorContext(QObject* parent)
    : QObject(parent)
    , m_isMaster(false)
    , m_startTime(QDateTime::currentDateTime())
    , m_daemonPid(0)
    , m_registry(nullptr)
    , m_shuttingDown(false)
    , m_heartbeatTracker(nullptr)
    , m_systemMonitor(nullptr)
{
}

SupervisorContext::~SupervisorContext()
{
    // 不删除组件，它们由Supervisor管理
}
