#pragma once

#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QVariantMap>

class QQmlEngine;
class QWindow;

/**
 * @brief 工业上位机菜单 DLL 可选实现的 C++ 接口（与 qt-base 同编译器 / Qt 版本）
 *
 * 与 WorkbenchModuleExports（C ABI / wb_get_exports）配合使用：
 * - 展示与 QML 路径仍以 WorkbenchModuleExports::main_qml_path 为准；
 * - 本接口用于：命令派发、页面显隐、模块级资源初始化等扩展能力。
 *
 * 宿主通过 QLibrary 解析 createMenuModule / destroyMenuModule（见 IMenuModule.cpp 注释中的导出宏）。
 *
 * 注意：跨 MSVC / MinGW 混用会导致 ABI 不一致，现场应统一 kit。
 */
class IMenuModule : public QObject
{
    Q_OBJECT
public:
    ~IMenuModule() override = default;

    /// 模块标识，建议与 WorkbenchModuleExports::module_id 一致
    virtual QString moduleId() const = 0;

    /// 在 QQmlEngine 可用后调用（可与 wb_get_exports::on_engine_init 合并调用）
    virtual bool initialize(QQmlEngine* engine) = 0;

    /// 切换到指定子路由（如 tune / calib），对应 menu.json 中 route 后缀
    virtual void activateRoute(const QString& subRoute) = 0;

    /// 可选：宿主主窗口，用于模态对话框附着
    virtual void setHostWindow(QWindow* window) { Q_UNUSED(window) }

    /// 工业场景常用：执行命令字（来自菜单或快捷键）
    virtual bool executeCommand(const QString& commandId, const QVariantMap& args)
    {
        Q_UNUSED(commandId)
        Q_UNUSED(args)
        return false;
    }

    /// 卸载前调用
    virtual void shutdown() = 0;

protected:
    explicit IMenuModule(QObject* parent = nullptr) : QObject(parent) {}
};

#if defined(IMENU_MODULE_STATIC_DEFINE)
// 静态插件可直链，无需导出
#else
#    define IMENU_MODULE_EXPORT Q_DECL_EXPORT
#    define IMENU_MODULE_IMPORT Q_DECL_IMPORT
#endif

/**
 * DLL 须导出（extern "C"）：
 *   IMenuModule* createMenuModule();
 *   void destroyMenuModule(IMenuModule* p);
 *
 * 宿主侧用 QLibrary::resolve 加载；destroy 在卸载 DLL 前调用。
 */
