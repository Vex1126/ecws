pragma Singleton
import QtQuick

/**
 * 全应用统一路由表：与 C++ 工作台插件里 `moduleId` + `itemId`（cb_child_menu_json）及
 * `MenuCatalogModel` 内置 `builtin:*` 保持一致。新 UI 请只使用本单例中的字符串，
 * 通过 `ApplicationWindow.navigateToRoute(AppRoutes.xxx)` 或 `shell.navigateToRoute(...)` 跳转。
 *
 * 参考源：
 * - mass_spectrograph/ms-core/MsCoreWorkbenchPlugin.cpp
 * - mass_spectrograph/acquire/ms_acquire_workbench_plugin/MsAcquireWorkbenchPlugin.cpp
 * - qt-base/framework/src/menu/MenuCatalogModel.cpp（builtin 枚举）
 */
QtObject {
    // --- builtin（Main.qml viewStack / home tabs）---
    readonly property string builtinHome: "builtin:home"
    readonly property string builtinUser: "builtin:user"
    readonly property string builtinSettings: "builtin:settings"
    readonly property string builtinAudit: "builtin:audit"
    readonly property string builtinLog: "builtin:log"
    readonly property string builtinAbout: "builtin:about"
    readonly property string builtinLicense: "builtin:license"
    readonly property string builtinProcess: "builtin:process"

}
