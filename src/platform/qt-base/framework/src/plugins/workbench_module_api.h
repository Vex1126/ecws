#pragma once

#include <QtCore/qglobal.h>

class QQmlEngine;

/**
 * 工作台业务模块 DLL 与 qt-base 之间的 C ABI（避免跨 DLL 导出 QObject 虚表不一致）。
 * DLL 需导出符号：wb_get_exports（见 WORKBENCH_MODULE_EXPORT_SYM）。
 *
 * child_menu_json: UTF-8 JSON 数组，描述挂在本模块下的子菜单（可嵌套 children），元素字段见《菜单解决方案》。
 * 无子菜单时返回 "[]"。
 */
struct WorkbenchModuleExports {
    int version; // 1
    const char* (*module_id)(void);
    const char* (*display_title)(void);
    /** UTF-8 JSON 数组 */
    const char* (*child_menu_json)(void);
    /** SVG 图标名，与 qtbase SVG.qml 一致 */
    const char* (*icon_name)(void);
    /** 主界面 QML：qrc:/ 或 file:/// 绝对路径 */
    const char* (*main_qml_path)(void);
    /** 可选：注册类型、追加 importPath；返回 0 成功 */
    int (*on_engine_init)(QQmlEngine* engine);
};

using WbGetExportsFn = const WorkbenchModuleExports* (*)();

#if defined(_WIN32)
#    define WB_CDECL __cdecl
#else
#    define WB_CDECL
#endif

#define WORKBENCH_MODULE_EXPORT_SYM "wb_get_exports"
