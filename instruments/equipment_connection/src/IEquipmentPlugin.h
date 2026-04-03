#pragma once

#include <QtCore/QObject>
#include <QtCore/QString>

namespace Ms {

class CANManager;

/**
 * @brief 设备插件接口 - 子模块 DLL 实现
 * 质谱仪（MS：真空、离子源/光学、Q1/碰撞池/Q3、检测器、采集与调谐等）、
 * 液相色谱（LC：泵、柱温箱、进样器、阀与联动）等实现此接口。
 * 上位机通信参数总表见 docs/LC-MS液质联用仪上位机通信全参数清单.md；各插件自带
 * config/*_parameter_catalog.json（如质谱 ms_parameter_catalog.json、液相 lc_parameter_catalog.json）。
 *
 * 开机自检（POST）：由 equipment_connection 中的 EquipmentConnection::runPowerOnSelfTest()
 * 依次检查 CAN 与各插件 powerOnSelfTest()；可选在 equipment.json 中 powerOnSelfTestOnStartup
 * 在 init 成功后自动执行一次。
 */
class IEquipmentPlugin
{
public:
    virtual ~IEquipmentPlugin() = default;

    /// 插件 ID，如 "mass_spectrometer"
    virtual QString pluginId() const = 0;

    /// 显示名称，如 "质谱仪"
    virtual QString displayName() const = 0;

    /// 初始化，传入 CAN 管理器供命令交互
    virtual bool init(CANManager *can) = 0;

    /// 关闭
    virtual void shutdown() = 0;

    /// QML 模块 URI，供主程序加载视图，如 "Ms.MassSpectrometer"
    virtual QString qmlModuleUri() const = 0;

    /// QML 主视图组件名，如 "MainView"
    virtual QString qmlMainComponent() const = 0;

    /// 一行或多行实时状态摘要（通信、子模块等），供列表与详情展示
    virtual QString liveStatusSummary() const = 0;

    /// 开机自检（POST）。返回空字符串表示通过；非空为失败原因（简短，供 UI 展示）。
    /// 可与 CAN 遥测、关键寄存器/状态轮询等结合实现。
    virtual QString powerOnSelfTest() = 0;
};

} // namespace Ms

#define IEquipmentPlugin_iid "Ms.EquipmentPlugin/1.1"
Q_DECLARE_INTERFACE(Ms::IEquipmentPlugin, IEquipmentPlugin_iid)
