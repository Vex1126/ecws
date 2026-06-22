# 工业级质谱仪上位机日志 DLL - CMake 工程
# Qt 6.5, C++17, 仅依赖 Qt Core, 跨 Windows/Linux

cmake_minimum_required(VERSION 3.16)
project(qt-log VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)

# 查找 Qt6 Core
find_package(Qt6 REQUIRED COMPONENTS Core)

# 共享库：Windows 生成 .dll + .lib，Linux 生成 .so
qt_add_library(LoggerDll SHARED
    src/LoggerDll.cpp
    src/LoggerQtSink.cpp
)
# 显式生成 LoggerImpl 的 MOC（Q_OBJECT 类）
# 使用变量形式：header 的 moc 输出不会自动加入 target，需手动添加
qt6_wrap_cpp(MOC_SOURCES src/LoggerImpl.h TARGET LoggerDll)
target_sources(LoggerDll PRIVATE ${MOC_SOURCES})

# 构建时定义，用于导出符号
target_compile_definitions(LoggerDll PRIVATE LOGGERDLL_LIBRARY)

# 链接 Qt Core
target_link_libraries(LoggerDll PRIVATE Qt6::Core)

# 包含目录
target_include_directories(LoggerDll
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/src>
        $<INSTALL_INTERFACE:include>
)

# Linux: 设置符号可见性，使 LOGGERDLL_EXPORT 生效
if(UNIX AND NOT APPLE)
    set_target_properties(LoggerDll PROPERTIES
        CXX_VISIBILITY_PRESET hidden
        VISIBILITY_INLINES_HIDDEN ON
    )
endif()

# 安装规则
install(TARGETS LoggerDll
    RUNTIME DESTINATION bin
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
)
install(FILES src/LoggerDll.h DESTINATION include)
install(FILES config/logger.conf DESTINATION etc OPTIONAL)
