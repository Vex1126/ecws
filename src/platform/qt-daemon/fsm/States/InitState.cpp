#include "InitState.h"
#include "supervisor/SupervisorContext.h"
#include "config/ConfigLoader.h"
#include "config/ProcessConfigDef.h"
#include "config/ProcessConfigMapping.h"
#include <QCoreApplication>
#include "LoggerDll.h"

static QList<ProcessConfigDef> defaultProcessConfigs()
{
    QList<ProcessConfigDef> configs;
    auto add = [&configs](const QString& name, int order, bool enabled, int delay, bool windowVisible,
                          const QString& param, const QString& processRole) {
        ProcessConfigDef pc;
        pc.name = name;
        pc.startupOrder = order;
        pc.enabled = enabled;
        pc.startupDelayMs = delay;
        pc.windowVisible = windowVisible;
        pc.parameter = param;
        pc.processRole = processRole;
        configs << pc;
    };
    add(QStringLiteral("ecws-master"), 0, true, 0, false, QStringLiteral(""),
        QLatin1String(DaemonProcessRoles::kSelfMaster));
    add(QStringLiteral("ecws-slave"), 1, true, 1000, false, QStringLiteral(""),
        QLatin1String(DaemonProcessRoles::kSelfSlave));
    return configs;
}

InitState::InitState(SupervisorContext* context, QState* parent)
    : QState(parent)
    , m_context(context)
    , m_configLoaded(false)
    , m_componentsInitialized(false)
{
    setObjectName("InitState");
}

void InitState::onEntry(QEvent* event)
{
    QState::onEntry(event);
    Logger_InfoM("system", "InitState", "Entering InitState");

    // 组件已经在 Supervisor::initializeComponents() 中初始化完成
    // 所以这里只需要加载配置即可
    m_componentsInitialized = true;

    // 加载配置（JSON：config/daemon/supervisor.json、processes.json）
    ConfigLoader loader;
    const QString configDir = ConfigLoader::defaultDaemonConfigDir();
    if (loader.loadConfig(m_context->config(), configDir)) {
        m_configLoaded = true;
    } else {
        Logger_WarnM("system", "InitState", "Failed to load config, using defaults");
        m_context->config().loadDefaults();
        m_configLoaded = true;
    }

    // 加载进程配置
    QList<ProcessConfigDef> processConfigs;
    if (loader.loadProcessConfigs(processConfigs, configDir)) {
        m_context->setProcessConfigs(processConfigs);
    } else {
        Logger_WarnM("system", "InitState", "Failed to load process configs, using defaults");
        processConfigs = defaultProcessConfigs();
        m_context->setProcessConfigs(processConfigs);
    }

    onConfigLoaded();
}

void InitState::onExit(QEvent* event)
{
    QState::onExit(event);
    Logger_InfoM("system", "InitState", "Exiting InitState");
}

void InitState::onConfigLoaded()
{
    if (m_configLoaded && m_componentsInitialized) {
        emit initialized();
    }
}

void InitState::onComponentsInitialized()
{
    m_componentsInitialized = true;
    if (m_configLoaded && m_componentsInitialized) {
        emit initialized();
    }
}
