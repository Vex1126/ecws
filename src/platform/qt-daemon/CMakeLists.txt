cmake_minimum_required(VERSION 3.16)
project(qt-daemon VERSION 1.0.0 LANGUAGES CXX)

# C++17
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(CMAKE_AUTOMOC ON)
set(CMAKE_INCLUDE_CURRENT_DIR ON)

# Qt 6.5
set(CMAKE_PREFIX_PATH "$ENV{Qt6_DIR}" CACHE PATH "Qt6 installation path")
find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Quick QuickControls2 StateMachine Network Sql)
find_package(Qt6 QUIET COMPONENTS LinguistTools)

# 子进程加载 qtbase 时需注入 DatabaseManager / BrandConfig（与独立 qt-base 主程序逻辑一致）
if(NOT TARGET qt-base-core)
    message(FATAL_ERROR "qt-daemon: qt-base-core target not found; add src/platform/qt-base before qt-daemon")
endif()

# Supervisor核心模块
set(SUPERVISOR_SOURCES
    supervisor/Supervisor.cpp
    supervisor/SupervisorContext.cpp
    supervisor/SupervisorConfig.cpp
    supervisor/SupervisorQmlBridge.cpp
)

# FSM状态机模块
set(FSM_SOURCES
    fsm/SupervisorFSM.cpp
    fsm/States/InitState.cpp
    fsm/States/ActiveState.cpp
    fsm/States/SuspectState.cpp
    fsm/States/RecoverState.cpp
    fsm/States/StandbyState.cpp
)

# 心跳模块
set(HEARTBEAT_SOURCES
    heartbeat/HeartbeatServer.cpp
    heartbeat/HeartbeatTracker.cpp
    heartbeat/HeartbeatPolicy.cpp
)

# IPC模块（含本地实现）
set(IPC_SOURCES
    ipc/MessageDef.cpp
    ipc/IPCServer.cpp
    ipc/IPCClient.cpp
    ipc/DaemonIpcServer.cpp
    ipc/DaemonIpcClient.cpp
)

# 主进程连接状态 UI
set(UI_SOURCES
    ui/ConnectionStatusModel.cpp
)

# 监控模块
set(MONITOR_SOURCES
    monitor/SystemMonitor.cpp
    monitor/ProcessMonitor.cpp
    monitor/HealthReport.cpp
)

# 恢复模块
set(RECOVERY_SOURCES
    recovery/RecoveryPlanner.cpp
    recovery/CooldownTimer.cpp
)

# 注册模块
set(REGISTRY_SOURCES
    registry/ProcessRegistry.cpp
    registry/RegistrationPolicy.cpp
)

# 配置模块
set(CONFIG_SOURCES
    config/ConfigLoader.cpp
    config/ConfigJsonStore.cpp
    config/DaemonIdentityLoader.cpp
)

# 日志模块
set(LOG_SOURCES
    log/DaemonLogger.cpp
    log/AuditLog.cpp
)

# 工具模块
set(UTILS_SOURCES
    utils/TimeUtils.cpp
    utils/Backoff.cpp
    utils/ProcessLock.cpp
    utils/ProcessPerformanceMonitor.cpp
    utils/ChildProcessPidFile.cpp
    utils/ProcessWindowVisibility.cpp
)

# 子进程模块
set(CHILD_SOURCES
    child/ChildProcessRunner.cpp
)

# Q_OBJECT 头文件（供 MOC 处理）
set(MOC_HEADERS
    supervisor/Supervisor.h
    supervisor/SupervisorContext.h
    ipc/IPCServer.h
    ipc/IPCClient.h
    ipc/DaemonIpcServer.h
    ipc/DaemonIpcClient.h
    child/ChildProcessRunner.h
    ui/ConnectionStatusModel.h
    fsm/SupervisorFSM.h
    fsm/States/InitState.h
    fsm/States/ActiveState.h
    fsm/States/SuspectState.h
    fsm/States/RecoverState.h
    fsm/States/StandbyState.h
    heartbeat/HeartbeatServer.h
    heartbeat/HeartbeatTracker.h
    monitor/SystemMonitor.h
    monitor/ProcessMonitor.h
    monitor/HealthReport.h
    recovery/RecoveryPlanner.h
    recovery/CooldownTimer.h
    registry/ProcessRegistry.h
    log/DaemonLogger.h
    log/AuditLog.h
    utils/ProcessLock.h
    utils/ProcessPerformanceMonitor.h
)

set(DAEMON_SOURCES
    main.cpp
    ${MOC_HEADERS}
    ${CHILD_SOURCES}
    ${SUPERVISOR_SOURCES}
    ${FSM_SOURCES}
    ${HEARTBEAT_SOURCES}
    ${IPC_SOURCES}
    ${UI_SOURCES}
    ${MONITOR_SOURCES}
    ${RECOVERY_SOURCES}
    ${REGISTRY_SOURCES}
    ${CONFIG_SOURCES}
    ${LOG_SOURCES}
    ${UTILS_SOURCES}
)
qt_add_resources(DAEMON_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/daemon.qrc")

# 嵌入 ms_*.qm（lrelease 由构建时生成）。.ts 在业务仓库 mass_spectrograph/translations/：
# 由上层 CMakeLists 传入 MS_TRANSLATIONS_DIR；未设置时再回退到旧路径或常见同级 mass_spectrograph 布局。
if(MS_TRANSLATIONS_DIR AND EXISTS "${MS_TRANSLATIONS_DIR}/ms_zh_CN.ts")
    set(MS_TS_DIR "${MS_TRANSLATIONS_DIR}")
elseif(EXISTS "${CMAKE_SOURCE_DIR}/translations/ms_zh_CN.ts")
    set(MS_TS_DIR "${CMAKE_SOURCE_DIR}/translations")
else()
    get_filename_component(_MS_TS_FALLBACK "${CMAKE_SOURCE_DIR}/../mass_spectrograph/translations" ABSOLUTE)
    if(EXISTS "${_MS_TS_FALLBACK}/ms_zh_CN.ts")
        set(MS_TS_DIR "${_MS_TS_FALLBACK}")
    else()
        set(MS_TS_DIR "${CMAKE_SOURCE_DIR}/translations")
    endif()
endif()
set(MS_QM_OUT "${CMAKE_BINARY_DIR}/translations_qm")
file(MAKE_DIRECTORY "${MS_QM_OUT}")
set(MS_QM_ZH "${MS_QM_OUT}/ms_zh_CN.qm")
set(MS_QM_EN "${MS_QM_OUT}/ms_en_US.qm")
if(TARGET Qt6::lrelease)
    add_custom_command(
        OUTPUT "${MS_QM_ZH}"
        COMMAND Qt6::lrelease "${MS_TS_DIR}/ms_zh_CN.ts" -qm "${MS_QM_ZH}"
        DEPENDS "${MS_TS_DIR}/ms_zh_CN.ts"
        COMMENT "lrelease ms_zh_CN"
        VERBATIM
    )
    add_custom_command(
        OUTPUT "${MS_QM_EN}"
        COMMAND Qt6::lrelease "${MS_TS_DIR}/ms_en_US.ts" -qm "${MS_QM_EN}"
        DEPENDS "${MS_TS_DIR}/ms_en_US.ts"
        COMMENT "lrelease ms_en_US"
        VERBATIM
    )
    # rcc 只接受 .qrc（XML），不能直接以 .qm 为输入；用生成的 qrc 引用 lrelease 产物
    get_filename_component(MS_QM_ZH_ABS "${MS_QM_ZH}" ABSOLUTE)
    get_filename_component(MS_QM_EN_ABS "${MS_QM_EN}" ABSOLUTE)
    file(TO_CMAKE_PATH "${MS_QM_ZH_ABS}" MS_QM_ZH_FOR_QRC)
    file(TO_CMAKE_PATH "${MS_QM_EN_ABS}" MS_QM_EN_FOR_QRC)
    set(MS_I18N_QRC "${CMAKE_CURRENT_BINARY_DIR}/ms_i18n.qrc")
    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/ms_i18n.qrc.in"
        "${MS_I18N_QRC}"
        @ONLY
    )
    # 仅变量用法 qt_add_resources(VAR file.qrc)；勿写成 target+FILES，否则会错误生成 qrc_FILES.cpp
    qt_add_resources(DAEMON_SOURCES "${MS_I18N_QRC}")
    set_source_files_properties("${MS_QM_ZH}" "${MS_QM_EN}" PROPERTIES GENERATED TRUE)
else()
    message(WARNING "Qt6::lrelease not found (install Qt Linguist). Building without ms translation resources.")
endif()

qt_add_executable(daemon ${DAEMON_SOURCES})

# primary-host 加载 ec.PrimaryUI + EIS 工作区时，默认 1MB 栈会在 QML/Canvas/拟合路径上溢出 (STATUS_STACK_OVERFLOW)。
if(WIN32)
    if(MINGW OR CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        target_link_options(daemon PRIVATE "-Wl,--stack,8388608")
    else()
        target_link_options(daemon PRIVATE "LINKER:/STACK:8388608")
    endif()
endif()

# 将 UI、日志配置及守护进程默认 JSON 配置复制到可执行文件目录（对外可编辑）
add_custom_command(TARGET daemon POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_FILE_DIR:daemon>/ui"
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_FILE_DIR:daemon>/config"
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_FILE_DIR:daemon>/config/daemon"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${CMAKE_CURRENT_SOURCE_DIR}/ui/ConnectionStatus.qml
        "$<TARGET_FILE_DIR:daemon>/ui/ConnectionStatus.qml"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_LIST_DIR}/../qt-log/config/logger.conf"
        "$<TARGET_FILE_DIR:daemon>/config/logger.conf"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_SOURCE_DIR}/config/daemon/supervisor.json"
        "$<TARGET_FILE_DIR:daemon>/config/daemon/supervisor.json"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_SOURCE_DIR}/config/daemon/processes.json"
        "$<TARGET_FILE_DIR:daemon>/config/daemon/processes.json"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_LIST_DIR}/../qt-base/config/menu.json"
        "$<TARGET_FILE_DIR:daemon>/config/menu.json"
    COMMENT "Copy QML, logger.conf, daemon/menu JSON defaults to output dir"
)

target_include_directories(daemon PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(daemon
    PRIVATE
    LoggerDll
    qt-base-core
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::StateMachine
    Qt6::Network
    Qt6::Sql
)
if(MS_EC_USE_BENTCHTOP_PACKAGES)
    target_compile_definitions(daemon PRIVATE MS_EC_USE_BENTCHTOP_PACKAGES=1)
endif()
include("${CMAKE_SOURCE_DIR}/cmake/EcHostLinkBentchtop.cmake")
ec_host_link_bentchtop_shell(daemon)

# Windows 下链接 psapi（进程内存信息）
if(WIN32)
    target_link_libraries(daemon PRIVATE psapi)
endif()

# Debug 构建显示控制台，便于查看日志和诊断；Release 无控制台
if(NOT EC_HOST_DAEMON_EXE_NAME)
    set(EC_HOST_DAEMON_EXE_NAME "ecws-daemon")
endif()
set_target_properties(daemon PROPERTIES
    WIN32_EXECUTABLE $<NOT:$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>>
    OUTPUT_NAME "${EC_HOST_DAEMON_EXE_NAME}"
)

if(WIN32)
    ec_host_apply_windows_app_icon(daemon)
endif()

# QML 调试器 / Inspector（WelcomeView 等在 --child=primary-host 子进程内加载）
target_compile_definitions(daemon PRIVATE
    $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>
)

# 安装规则（供 mass_spectrograph 预编译依赖：host-daemon + 运行时配置）
include(GNUInstallDirs)

install(TARGETS daemon
    RUNTIME DESTINATION bin
)

install(FILES ui/ConnectionStatus.qml
    DESTINATION bin/ui
)
install(DIRECTORY config/daemon/
    DESTINATION bin/config/daemon
    FILES_MATCHING PATTERN "*.json"
)
install(FILES "${CMAKE_CURRENT_LIST_DIR}/../qt-log/config/logger.conf"
    DESTINATION bin/config
    OPTIONAL
)

include("${CMAKE_SOURCE_DIR}/cmake/EcHostDeployBentchtop.cmake")
ec_host_deploy_bentchtop_for_target(daemon)
