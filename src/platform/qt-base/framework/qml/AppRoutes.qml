pragma Singleton
import QtQuick

/**
 * 全应用统一路由表：与 C++ 工作台插件里 `moduleId` + `itemId`（cb_child_menu_json）及
 * `MenuCatalogModel` 内置 `builtin:*` 保持一致。新 UI 请只使用本单例中的字符串，
 * 通过 `ApplicationWindow.navigateToRoute(AppRoutes.xxx)` 或 `shell.navigateToRoute(...)` 跳转。
 *
 * 参考源：
 * - mass_spectrograph/ms-core/MsCoreWorkbenchPlugin.cpp
 * - mass_spectrograph/tune_calib/tune_calib_plugin/TuneCalibWorkbenchPlugin.cpp
 * - mass_spectrograph/acquire/ms_acquire_workbench_plugin/MsAcquireWorkbenchPlugin.cpp
 * - mass_spectrograph/data_process/process_core_plugin/ProcessCoreWorkbenchPlugin.cpp
 * - qt-base/framework/src/menu/MenuCatalogModel.cpp（builtin 枚举）
 */
QtObject {
    // --- builtin（Main.qml viewStack / SecondaryNavBar）---
    readonly property string builtinHome: "builtin:home"
    readonly property string builtinUser: "builtin:user"
    readonly property string builtinRole: "builtin:role"
    readonly property string builtinFunction: "builtin:function"
    readonly property string builtinSettings: "builtin:settings"
    readonly property string builtinAudit: "builtin:audit"
    readonly property string builtinLog: "builtin:log"
    readonly property string builtinAbout: "builtin:about"
    readonly property string builtinLicense: "builtin:license"
    readonly property string builtinProcess: "builtin:process"
    readonly property string builtinOpsDebug: "builtin:ops_debug"

    // --- ms_core（MsCoreWorkbenchPlugin.cpp itemId）---
    readonly property string moduleMsCore: "ms_core"
    readonly property string msCoreInstrumentManagement: "plugin:ms_core/instrument_management"
    readonly property string msCoreProjectManagement: "plugin:ms_core/project_management"
    readonly property string msCoreMethodManagement: "plugin:ms_core/method_management"
    /// HomeView.qml routeSuffix 等与 plugin:ms_core/<suffix> 拼接解析用
    readonly property string msCoreRoutePrefix: "plugin:ms_core/"

    // --- tune_calib（TuneCalibWorkbenchPlugin.cpp itemId）---
    readonly property string moduleTuneCalib: "tune_calib"
    /// WorkbenchModuleHost 注册的模块根路由 plugin:<moduleId>（无二级 item 时）
    readonly property string tuneCalibModule: "plugin:tune_calib"
    readonly property string tuneCalibTuningManagement: "plugin:tune_calib/tuning_management"
    readonly property string tuneCalibCalibrationManagement: "plugin:tune_calib/calibration_management"

    // --- ms_acquire_core（MsAcquireWorkbenchPlugin.cpp itemId）---
    readonly property string moduleMsAcquireCore: "ms_acquire_core"
    readonly property string msAcquireRoutePrefix: "plugin:ms_acquire_core/"
    readonly property string msAcquireAcquisitionManagement: "plugin:ms_acquire_core/acquisition_management"
    readonly property string msAcquireSequenceManagement: "plugin:ms_acquire_core/sequence_management"

    // --- process_core（ProcessCoreWorkbenchPlugin.cpp itemId）---
    readonly property string moduleProcessCore: "process_core"
    readonly property string processCoreRoutePrefix: "plugin:process_core/"
    readonly property string processQualitativeAnalysis: "plugin:process_core/qualitative_analysis"
    readonly property string processQuantitativeAnalysis: "plugin:process_core/quantitative_analysis"
    readonly property string processReportManagement: "plugin:process_core/report_management"

    /// 构造 plugin:<moduleId>/<itemId>（itemId 须与对应插件 JSON 一致）
    function pluginRoute(moduleId, itemId) {
        return "plugin:" + moduleId + "/" + itemId
    }
}
