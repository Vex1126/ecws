# MS 功能模块 Qt 迁移项目

将功能模块.md中列出的 21 个功能模块迁移为 Qt6 项目，每个模块为独立 DLL，使用 QML 构建 UI。

## 技术栈

- **C++17**
- **Qt 6.5+**（推荐 6.5 或更高）
- **CMake** 构建
- **QML** 界面，风格参考 `E:\code\qt\ms-qualitative`

## 模块列表

| 序号 | 模块目录 | 中文名 | QML URI |
|-----|----------|--------|---------|
| 1 | equipment_connection | 设备联通 | Ms.EquipmentConnection |
| 2 | mass_spectrometer | 质谱仪 | Ms.MassSpectrometer |
| 3 | liquid_chromatograph | 液相色谱仪 | Ms.LiquidChromatograph |
| 4 | autosampler | 自动进样器 | Ms.Autosampler |
| 5 | tune_calib_core | 调谐/校准核心（静态库） | — |
| 6 | tuning_management | 调谐管理 | Ms.TuningManagement |
| 7 | calibration_management | 校准管理 | Ms.CalibrationManagement |
| 8 | general_method | 通用方法 | Ms.GeneralMethod |
| 9 | tuning_method | 调谐方法 | Ms.TuningMethod |
| 10 | qualitative_method | 定性方法 | Ms.QualitativeMethod |
| 11 | quantitative_method | 定量方法 | Ms.QuantitativeMethod |
| 12 | acquisition_management | 采集管理 | Ms.AcquisitionManagement |
| 13 | sequence_management | 序列管理 | Ms.SequenceManagement |
| 14 | data_processing | 数据处理 | Ms.DataProcessing |
| 15 | data_analysis | 数据分析 | Ms.DataAnalysis |
| 16 | qualitative_analysis | 定性分析 | Ms.QualitativeAnalysis |
| 17 | quantitative_analysis | 定量分析 | Ms.QuantitativeAnalysis |
| 18 | algorithm_management | 算法管理 | Ms.AlgorithmManagement |
| 19 | storage_management | 保管管理 | Ms.StorageManagement |
| 20 | template_editing | 模板编辑 | Ms.TemplateEditing |
| 21 | report_generation | 报告生成 | Ms.ReportGeneration |

## 构建

```bash
# 配置（指定 Qt 路径，按实际安装调整）
cmake -B build -DCMAKE_PREFIX_PATH="E:/Qt/6.5.3/msvc2019_64"
# 或 MinGW
cmake -B build -DCMAKE_PREFIX_PATH="E:/Qt/6.10.1/mingw_64" -G "Ninja"

# 编译
cmake --build build
```

每个模块会生成对应的 DLL（Windows）或 .so（Linux）文件。

## 目录结构

```
try/
├── CMakeLists.txt           # 根配置，包含 21 个子模块
├── equipment_connection/
│   ├── CMakeLists.txt
│   ├── config/
│   │   └── equipment.json      # CAN 与插件加载顺序
│   ├── src/                    # CAN、插件加载、EquipmentConnection、设备列表模型
│   └── qml/
│       └── MainView.qml        # 设备模块列表 + 详情弹窗；showPage 控制是否显示界面（默认 true）
├── mass_spectrometer/
│   └── ...
└── report_generation/
    └── ...
```

### 设备联通（equipment_connection）界面开关

- **`MainView.showPage`**（默认 `true`）：为 `false` 时仅加载 CAN/子插件，不显示列表与错误区等 UI。
- **`EquipmentConnection.init(path, showPage)`**：第二参数为 `false` 时等同先隐藏界面再初始化；单参数 **`init(path)`** 不改变当前 `showPage`。
- **C++**：`setShowPage(false)` 后调用 `init(path)` 即可后台加载。

## UI 风格（参考 ms-qualitative）

- 标题栏高度：32px
- 行高：24px
- 字体：10px 内容，13px 标题
- 颜色：`#333` 正文、`#666` 次要、`#f5f5f5` 悬浮、`#e3f2fd` 选中、`#2a7fd4` 主色

## Session Summary

### 2026-03-25 今日工作（精简）

- **主要产出**:
  - 修复 `host-daemon` 退出阶段潜在崩溃风险（清理退出回调捕获/生命周期风险点）。
  - 新增电化学 UI 三个独立模块（DLL/QML module）：`Ms.ECControl`、`Ms.ECGraph`、`Ms.ECDataProcessing`；其中 `Ms.ECDataProcessing` 内含 TabBar 将三者拼装复刻图片布局。
  - 将 `Ms.ECDataProcessing` 集成到 `qt-base|Main` 主界面（`Main.qml` 新增 `viewIndex=8`），并同步更新 `SideBar.qml` / `SecondaryNavBar.qml` 的路由入口。
  - 为保证运行时可 `import`，将三个模块的 QML 输出目录部署到 `${CMAKE_BINARY_DIR}/bin/Ms/...`。
  - 精简工程：从根 `CMakeLists.txt` 移除并物理删除多余模块（仪器 MS/LC、调谐校准、方法、项目、报告子模块、采集、数据处理定性/定量、`ms-files` 等）。
  - 同步清理相关依赖与配置（如 `equipment_connection` 的 `equipment.json` 插件列表、构建拷贝规则、`ms-lupdate` 扫描项）。
- **涉及技术**: CMake、Qt6、C++17。
- **改动文件/目录（概览）**:
  - 修改：`CMakeLists.txt`、`README.md`、`instruments/equipment_connection/*`
  - 删除：上述被移除模块的源码目录（以 `git status` 的 `D` 列表为准）

### 2026-03-25 今日工作（菜单动态化）

- **主要产出**:
  - 新增 `NavigationConfig`：从 `config/navigation.json` 生成顶部/侧边菜单模型。
  - 菜单改为模型驱动：`TopNavBar.qml` / `SideBar.qml` / `SecondaryNavBar.qml` 动态生成。
  - 路由改为 `viewIndex`：`Main.qml` 按配置切换页面；修复 `ChildProcessRunner` 为 `qtbase|Main` 注入 `navigationConfig`。

- **关键决策**:
  - 以 `viewIndex` 作为唯一路由字段，配置仅需调整 `navigation.json`（缺失则回退默认模型）。

- **涉及技术**: Qt6、QML、C++17、CMake、JSON 配置加载。

- **改动文件/目录（概览）**:
  - 新增：`qt_commons/qt-base/config/navigation.json`、`NavigationConfig.{h,cpp}`
  - 修改：`TopNavBar.qml`、`SideBar.qml`、`SecondaryNavBar.qml`、`Main.qml`、`qt-daemon/child/ChildProcessRunner.cpp`、`dataprocess/ec_data_processing/qml/MainView.qml`

### 2026-03-26 本次会话（电化学可插拔架构）

- **主要目的**:
  - 结合当前仓库结构（排除 `ms-qa`、`workstation`）输出一套面向电化学工作站的可插拔代码架构，重点解决底层协议实现与 UI 展示、数据处理解耦问题。

- **关键完成项**:
  - 重写 `Suggest.md`，基于现有模块（`equipment_connection`、`ec_control`、`ec_data_processing`、`ec_graph` 等）给出分层映射与职责边界。
  - 给出面向 `workstation` 的协议适配边界设计：`Transport -> Protocol Adapter -> Service -> ViewModel/UI`。
  - 定义可插拔核心接口建议（`ITransport`、`IProtocolCodec`、`IDeviceService`、`IDataPipeline`）及配置驱动装配方案。
  - 输出分阶段落地路径（先立接口边界，再拆协议与业务，再统一数据总线，最后插件化扩展）。

- **关键决策与方案**:
  - 将 `workstation` 视为外部协议提供方，仅在 `ec-host` 保留稳定“契约对象”与版本治理机制，不耦合下位机内部实现。
  - UI 仅依赖服务与标准化数据模型，不直接访问协议字节流与通信线程对象。
  - 图形展示与数据处理通过统一数据流解耦，支持后续算法/协议替换时最小改动。

- **涉及技术**:
  - C++17、Qt6/QML、CMake、插件化架构、配置驱动装配、分层解耦设计。

- **本次改动文件**:
  - 修改：`Suggest.md`
  - 修改：`README.md`

### 2026-03-26 本次会话（阶段一代码骨架落地）

- **主要目的**:
  - 在 `instruments/equipment_connection` 建立可插拔架构的第一阶段代码骨架（接口与工厂），并保持现有行为不变。

- **关键完成项**:
  - 新增架构接口骨架：`ITransport`、`IProtocolCodec`、`IDeviceService`、`IDataPipeline`。
  - 新增默认传输实现：`CanManagerTransport`，内部复用既有 `CANManager`。
  - 新增运行时工厂：`EquipmentRuntimeFactory`，按配置创建默认传输实例。
  - 改造 `EquipmentPluginLoader::initCAN`：从直接调用 `CANManager::init` 改为通过工厂创建并打开传输对象；保持底层仍为同一 CAN 实现。
  - 更新 `equipment_connection` 模块 `CMakeLists.txt`，纳入新增骨架文件。

- **关键决策与方案**:
  - 采用“先加抽象、后迁移实现”的增量策略，避免一次性重构带来行为风险。
  - 默认工厂继续绑定现有 `CANManager` 路径，保证功能与通信行为一致。
  - 保留 `EquipmentPluginLoader::canManager()` 与现有插件初始化路径，避免影响已有插件接口 `IEquipmentPlugin::init(CANManager*)`。

- **涉及技术**:
  - C++17、Qt6（QObject/信号槽）、CMake、工厂模式、接口抽象分层。

- **本次改动文件**:
  - 新增：`instruments/equipment_connection/src/architecture/ITransport.h`
  - 新增：`instruments/equipment_connection/src/architecture/IProtocolCodec.h`
  - 新增：`instruments/equipment_connection/src/architecture/IDeviceService.h`
  - 新增：`instruments/equipment_connection/src/architecture/IDataPipeline.h`
  - 新增：`instruments/equipment_connection/src/architecture/CanManagerTransport.h`
  - 新增：`instruments/equipment_connection/src/architecture/CanManagerTransport.cpp`
  - 新增：`instruments/equipment_connection/src/architecture/EquipmentRuntimeFactory.h`
  - 新增：`instruments/equipment_connection/src/architecture/EquipmentRuntimeFactory.cpp`
  - 修改：`instruments/equipment_connection/src/EquipmentPluginLoader.h`
  - 修改：`instruments/equipment_connection/src/EquipmentPluginLoader.cpp`
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-26 本次会话（协议主路径打通占位）

- **主要目的**:
  - 增加 `IProtocolCodec` 默认实现占位（透传/无状态），并在 `EquipmentConnection` 打通“命令入口 -> codec -> transport”主路径。

- **关键完成项**:
  - 新增 `PassThroughProtocolCodec`（实现 `IProtocolCodec`），`encode()` 透传，`feed()` 无状态回传。
  - 在 `EquipmentPluginLoader` 暴露 `transport()` 访问口，供上层链路接入。
  - 在 `EquipmentConnection` 新增 `Q_INVOKABLE bool sendCommand(const QByteArray&, int frameId)` 作为架构命令入口。
  - 在初始化成功后建立回流链路：`transport.readyRead -> codec.feed -> protocolPayloadDecoded`（仅占位，不接真实业务处理）。
  - 更新 `equipment_connection` 的 `CMakeLists.txt`，纳入新增 codec 实现文件。

- **关键决策与方案**:
  - 采用“透传 codec + 占位信号”策略，先验证架构主路径与边界，不提前绑定具体协议字段。
  - 保持现有遥测链路与插件初始化流程不变，避免影响当前功能稳定性。

- **涉及技术**:
  - C++17、Qt6（Q_INVOKABLE/信号槽）、CMake、接口抽象与增量重构。

- **本次改动文件**:
  - 新增：`instruments/equipment_connection/src/architecture/PassThroughProtocolCodec.h`
  - 新增：`instruments/equipment_connection/src/architecture/PassThroughProtocolCodec.cpp`
  - 修改：`instruments/equipment_connection/src/EquipmentPluginLoader.h`
  - 修改：`instruments/equipment_connection/src/Plugin.h`
  - 修改：`instruments/equipment_connection/src/Plugin.cpp`
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-26 本次会话（workstation 协议 C++ 化）

- **主要目的**:
  - 将下位机 `workstation` 的 protobuf 协议定义与 Python `Workstation.py` 核心通信逻辑迁移为上位机可调用的 C++ 能力，且不改 `workstation` 目录内容。

- **关键完成项**:
  - 在 `equipment_connection` 中新增 `WorkstationProtocolClient`，提供 C++ 侧协议封包/解包主链路能力。
  - 实现与 Python 版本对应的关键流程：`protobuf Serialize/Parse`、XOR 校验、HDLC 转义封包/拆包、流式 `feed()` 解析。
  - 实现请求构建入口：基础 `makeSimpleRequest()`、`makeCommandRequest()`、`makeDataRequest()`，供 UI/方法层直接调用。
  - CMake 增加 `workstation` protobuf 代码复制与构建：将 `workstation_.pb.h/.pb.cc` 自动复制到上位机 build 目录再编译，避免改动下位机目录。
  - 增加 protobuf/OpenSSL 依赖接入逻辑：检测到依赖时启用功能；缺失时给出构建告警。

- **关键决策与方案**:
  - 采用“构建期复制”策略而不是直接修改/搬运下位机源码，满足边界要求并减少维护冲突。
  - 协议能力落位到 `instruments/equipment_connection/src/workstation`，与设备接入层相邻，便于后续被 `ec_control` 或其他模块复用。
  - AES 实现使用 OpenSSL（若可用），与 Python 侧 AES-CBC 处理保持一致；无 OpenSSL 时通过编译提示明确能力降级。

- **涉及技术**:
  - C++17、Qt6、Google Protobuf、OpenSSL(AES-CBC)、CMake 自定义拷贝/目标装配。

- **本次改动文件**:
  - 新增：`instruments/equipment_connection/src/workstation/WorkstationProtocolClient.h`
  - 新增：`instruments/equipment_connection/src/workstation/WorkstationProtocolClient.cpp`
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-26 本次会话（protobuf 版本兼容修复）

- **主要目的**:
  - 修复 `workstation_.pb.h` 与本机 protobuf runtime 版本不一致导致的编译失败。

- **关键完成项**:
  - 将 `equipment_connection` 的 protobuf 集成方式从“复制下位机已生成 `pb.cc/pb.h`”改为“基于 `workstation_.proto` 在上位机构建时用本机 `protoc` 重新生成 C++ 代码”。
  - 保留生成目录在上位机构建树下，不改动 `workstation` 下位机源码目录。

- **关键决策与方案**:
  - 使用同一套本机 protobuf 头文件/runtime/protoc 生成并编译，消除 cross-version runtime 不兼容。

- **涉及技术**:
  - CMake 自定义命令、Protobuf(protoc/libprotobuf)。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-26 本次会话（x86_64 与 arm64 依赖冲突处理）

- **主要目的**:
  - 修复 `equipment_connection` 在 macOS 构建时因 `x86_64` 目标链接到 `arm64` 的 protobuf/OpenSSL 产生的未定义符号错误。

- **关键完成项**:
  - 在 `equipment_connection` CMake 中增加依赖来源优先级与兼容判断（Conda 路径优先、并对 homebrew 依赖做告警判定）。
  - 当检测到 protobuf/OpenSSL 来自 `/opt/homebrew`（通常为 arm64）而当前 kit 可能为 x86_64 时，自动禁用 `workstation_proto` 与 AES 能力，避免链接失败。
  - 验证 `cmake --build ... --target equipment_connection` 已可通过（该 kit 下 workstation protobuf/AES 被安全降级关闭）。

- **关键决策与方案**:
  - 优先保证主工程可构建；在依赖架构不一致时采取“功能降级但可编译”的保守策略。
  - 保留 workstation 协议 C++ 代码与集成路径，待依赖架构统一后可恢复启用。

- **涉及技术**:
  - CMake 依赖发现与条件编译、macOS 多架构链接兼容处理、Qt 模块增量集成。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-26 本次会话（WorkstationService 落地）

- **主要目的**:
  - 新增 `WorkstationService`，承接 `Workstation.py` 中缺失的会话、请求队列、响应分发与高层命令入口。

- **关键完成项**:
  - 新增会话管理：`setTransport/openSession/closeSession/isSessionOpen`。
  - 新增串行请求队列与超时控制：请求入队、单飞发送、超时回调、完成后自动发送下一条。
  - 新增响应分发：按 `MessageType` 分发到 `status/version/command/log/data/configure` 信号。
  - 新增高层命令 API：`requestVersion/start/pause/stop/runCommand/readData/getConfigure/setDhcp/setEthernet/reset/erase/programLine/applyConfigure`。
  - 将 `WorkstationService` 接入 `equipment_connection` 构建并完成编译验证。

- **关键决策与方案**:
  - 保持与现有 `ITransport + WorkstationProtocolClient` 分层一致，`WorkstationService` 只负责编排与状态管理。
  - 对 `TypeResponse` 加入 `Accepted -> Completed` 的等待逻辑，贴近 Python `waitUntilIdleOrError` 行为。

- **涉及技术**:
  - Qt6(QObject/QTimer/信号槽)、请求队列、异步超时控制、protobuf 消息分发。

- **本次改动文件**:
  - 新增：`instruments/equipment_connection/src/workstation/WorkstationService.h`
  - 新增：`instruments/equipment_connection/src/workstation/WorkstationService.cpp`
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-26 本次会话（QML 合并冲突处理）

- **主要目的**:
  - 解决 `framework` 下 5 个文件的 stash/apply 冲突，按“保留 upstream + 保留本地修改”完成合并。

- **关键完成项**:
  - 清理并合并 `Main.qml`、`TopNavBar.qml`、`SecondaryNavBar.qml`、`SideBar.qml`、`main.cpp` 的冲突标记。
  - 在导航层同时保留了路由驱动能力（`currentRoute`/`navigateToRoute`）和本地兼容字段（`currentViewIndex`/`navigationConfig`）。
  - 在 `main.cpp` 中同时保留并注入了 `idleSession`、`navigationConfig`、`workbenchPlugins` 三类上下文对象。
  - 完成编译验证：`qt-base-core` 与 `equipment_connection` 目标已通过构建。

- **关键决策与方案**:
  - 以 upstream 路由化主链路为核心，叠加 stashed 的配置兼容字段，避免单侧覆盖导致行为回退。
  - 冲突处理后优先做目标构建验证，确保不仅“语法无冲突”，也“链接可通过”。

- **涉及技术**:
  - Qt/QML、C++、CMake、冲突合并（stash re-apply 场景）。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`qt_commons/qt-base/framework/qml/components/TopNavBar.qml`
  - 修改：`qt_commons/qt-base/framework/qml/components/SecondaryNavBar.qml`
  - 修改：`qt_commons/qt-base/framework/qml/components/SideBar.qml`
  - 修改：`qt_commons/qt-base/framework/src/main.cpp`
  - 修改：`README.md`

### 2026-03-26 本次会话（顶级菜单不可见排查与修复）

- **主要目的**:
  - 排查主界面顶级菜单文案“看不见”的原因，并明确顶级菜单当前运行逻辑。

- **关键完成项**:
  - 定位根因：`TopNavBar` 的文本绑定仅按对象 `text` 取值，而当前 `Main.qml` 传入的是字符串数组（如“开始/系统/帮助”），导致渲染为空串。
  - 修复 `TopNavBar.qml` 文本绑定，兼容两类模型：`string[]` 与 `{ text: ... }[]`。
  - 完成 `qt-base-core` 目标编译验证，确认修复可通过构建。

- **关键决策与方案**:
  - 采用“向后兼容”方式修复渲染层，不改变 `Main.qml` 的数据构建逻辑，避免对插件化导航链路产生连带影响。

- **涉及技术**:
  - Qt/QML（Repeater/modelData 类型兼容）、CMake 增量构建。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/qml/components/TopNavBar.qml`
  - 修改：`README.md`

### 2026-03-26 本次会话（navigation.json topTabs 生效修复）

- **主要目的**:
  - 修复 `qt_commons/qt-base/config/navigation.json` 中 `topTabs` 已配置但未显示的问题。

- **关键完成项**:
  - 定位到 `TopNavBar.qml` 的 `Repeater` 实际绑定 `tabLabels`，未使用传入的 `topTabs`。
  - 新增 `effectiveTabs` 逻辑：优先使用 `topTabs`，为空时回退 `tabLabels`，兼容两套来源。
  - 调整“菜单配置未加载”提示条件，改为基于 `effectiveTabs` 判空。
  - 完成 `qt-base-core` 编译验证通过。

- **关键决策与方案**:
  - 采用“配置优先、默认兜底”的策略，既支持 `navigation.json` 配置化导航，也保留原有动态构建路径。

- **涉及技术**:
  - Qt/QML（Repeater 模型选择、属性优先级回退）、CMake 增量构建。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/qml/components/TopNavBar.qml`
  - 修改：`README.md`

### 2026-03-26 本次会话（顶级菜单双源合并）

- **主要目的**:
  - 按需求让顶级菜单同时使用两套来源，而非“topTabs 为空才回退 tabLabels”。

- **关键完成项**:
  - 在 `TopNavBar.qml` 增加 `effectiveTabs` 合并逻辑，按 `tabLabels + topTabs` 顺序汇总。
  - 增加按展示文案的去重策略，避免两套来源存在同名菜单时重复渲染。
  - 保持原有字符串模型与对象模型的兼容渲染能力。
  - 完成 `qt-base-core` 编译验证通过。

- **关键决策与方案**:
  - 采用“多源合并 + 去重”以满足配置化与运行时动态菜单并存场景，降低单源覆盖带来的可见性问题。

- **涉及技术**:
  - Qt/QML（只读派生属性、数组合并、模型兼容渲染）、CMake 增量构建。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/qml/components/TopNavBar.qml`
  - 修改：`README.md`

### 2026-03-26 本次会话（QML 运行期告警清理）

- **主要目的**:
  - 清理运行期集中出现的 QML 告警（`SecurityAuditView` 循环绑定、`index` 未定义、layout/anchors 冲突、`Qt.binding()` 误用）。

- **关键完成项**:
  - 修复 `SecurityAuditView.qml` 中 `TabBar/TabButton` 的 `implicitWidth/implicitHeight` 循环绑定链，改为稳定尺寸与 `anchors.fill`。
  - 修复 `SecurityAuditView.qml` 列表 delegate 的 `index` 访问，显式声明 `required property int index`。
  - 修复 `AboutView.qml` 根项与布局系统冲突，移除被布局管理项上的 `anchors.fill`。
  - 修复 `UserManagementTabContent.qml` 中 `Qt.binding()` 在声明式绑定中的误用，改为直接绑定表达式。
  - 完成 `qt-base-core` 编译验证通过。

- **关键决策与方案**:
  - 优先处理会触发高频控制台噪声且影响 UI 稳定性的绑定环路与未定义变量问题，保持现有业务行为不变。

- **涉及技术**:
  - Qt/QML（Binding 依赖环分析、Layout 约束、声明式绑定语法）、CMake 增量构建。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/audit/qml/SecurityAuditView.qml`
  - 修改：`qt_commons/qt-base/framework/qml/help/AboutView.qml`
  - 修改：`qt_commons/qt-base/user/qml/views/usermanagement/UserManagementTabContent.qml`
  - 修改：`README.md`

### 2026-03-26 本次会话（顶部菜单配置化链路修复）

- **主要目的**:
  - 修复“点击控制/图形/数据处理不加载页面、无选中效果”，并落实“顶部菜单可配置且开始/系统/帮助非必选”。

- **关键完成项**:
  - 在 `Main.qml` 补全 `viewIndex 8..10` 与路由映射（`builtin:ec_control`/`builtin:ec_graph`/`builtin:ec_data_processing`）。
  - 将 `ECControl.MainView`、`ECGraph.MainView`、`ECDataProcessing.MainView` 纳入 `viewStack`，与 `currentViewIndex` 一致联动。
  - 将顶部高亮逻辑改为“`navigationConfig.topTabs` 优先”，根据配置项 `viewIndex` 定位 `currentTabIndex`。
  - 顶栏点击后，沿用“顶栏 -> 二级菜单首项 -> route/viewIndex -> 页面切换”链路，确保配置项可点击可切换。
  - 调整 `TopNavBar` 的有效模型策略为“配置优先，默认兜底”，满足可配置化场景。

- **关键决策与方案**:
  - 采用“配置为主、默认为辅”的导航方案，避免把默认菜单（开始/系统/帮助）强绑定到电化学工作站入口。

- **涉及技术**:
  - Qt/QML（StackLayout 索引路由映射、可配置导航模型）、CMake 增量构建。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`qt_commons/qt-base/framework/qml/components/TopNavBar.qml`
  - 修改：`README.md`

### 2026-03-26 本次会话（顶部菜单点击空对象修复）

- **主要目的**:
  - 修复点击配置化顶级菜单时报 `Cannot read property 'route' of undefined`，并保证控制/图形/数据处理可稳定跳转。

- **关键完成项**:
  - 在 `Main.qml` 的 `onTabClicked` 中增加“配置 tab 直跳”逻辑：优先读取 `navigationConfig.topTabs[index]` 的 `route/viewIndex`。
  - 为 secondary 菜单兜底链路增加完整空值保护（`items`、`items[0]`、`route`）。
  - 异常分支统一回退到 `builtin:home`，避免点击后无响应或脚本异常中断。
  - 完成 `qt-base-core` 编译验证通过。

- **关键决策与方案**:
  - 以“配置项直达”作为主路径，secondary 分组作为补充路径，避免顶栏与二级菜单分组长度不一致时访问越界。

- **涉及技术**:
  - Qt/QML（事件处理、空值保护、配置路由分发）、CMake 增量构建。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（equipment_connection 数据库抽象与建表）

- **主要目的**:
  - 在 `equipment_connection` 内建立独立数据库访问层，按抽象接口访问并使用 SQLite 实现，自动创建 `ec_device_info`、`ec_device_channel` 两张表。

- **关键完成项**:
  - 新增数据库连接配置与抽象接口：`DatabaseConnectionConfig`、`IDatabaseBackend`。
  - 新增 SQLite 后端实现：`SqliteDatabaseBackend`（封装 open/close/isOpen/database/lastErrorText）。
  - 新增后端工厂：`DatabaseBackendFactory`，业务层仅依赖抽象类型。
  - 新增 `EcDeviceDatabase`，统一封装建库与 schema 初始化（含外键与更新时间触发器）。
  - 在 `EquipmentConnection::doInit()` 中接入数据库初始化流程：启动时自动创建 `db/equipment_connection.db` 并建表。
  - 更新 `equipment_connection` CMake：纳入新文件并链接 `Qt6::Sql`。

- **关键决策与方案**:
  - 采用“业务层 -> 抽象接口 -> SQLite 实现”的分层，后续可平滑替换后端而不改业务调用。
  - 保持建表逻辑内聚在 `EcDeviceDatabase`，避免 SQL 分散在插件入口代码中。
  - 修正触发器目标表名为 `ec_device_info`，避免脚本里 `ec_device` 命名不一致导致触发器失效。

- **涉及技术**:
  - C++17、Qt6 Sql（QSqlDatabase/QSqlQuery）、SQLite、CMake 模块化装配。

- **本次改动文件**:
  - 新增：`instruments/equipment_connection/src/db/DatabaseConnectionConfig.h`
  - 新增：`instruments/equipment_connection/src/db/DatabaseBackendFactory.h`
  - 新增：`instruments/equipment_connection/src/db/DatabaseBackendFactory.cpp`
  - 新增：`instruments/equipment_connection/src/db/EcDeviceDatabase.h`
  - 新增：`instruments/equipment_connection/src/db/EcDeviceDatabase.cpp`
  - 新增：`instruments/equipment_connection/src/db/backends/IDatabaseBackend.h`
  - 新增：`instruments/equipment_connection/src/db/backends/SqliteDatabaseBackend.h`
  - 新增：`instruments/equipment_connection/src/db/backends/SqliteDatabaseBackend.cpp`
  - 修改：`instruments/equipment_connection/src/Plugin.h`
  - 修改：`instruments/equipment_connection/src/Plugin.cpp`
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-27 本次会话（删除 methods 模块目录）

- **主要目的**:
  - 删除 `methods/general_method` 与 `methods/ms_methods_core` 两个目录。

- **关键完成项**:
  - 删除 `methods/general_method` 下全部源码、QML 与 `CMakeLists.txt`。
  - 删除 `methods/ms_methods_core` 下全部核心模型源码与 `CMakeLists.txt`。
  - 清理上述目录及空子目录（`qml/components`、`qml`、`src`）本体。

- **关键决策与方案**:
  - 先按文件粒度删除，再执行空目录清理，确保删除操作可控且可验证。

- **涉及技术**:
  - 文件系统删除、目录清理。

- **本次改动文件**:
  - 删除：`methods/general_method/*`
  - 删除：`methods/ms_methods_core/*`
  - 修改：`README.md`

### 2026-03-27 本次会话（methods 骨架重建）

- **主要目的**:
  - 参考 `report/report_generation` 结构，在 `methods` 下重建可编译的模块骨架。

- **关键完成项**:
  - 新建 `methods/CMakeLists.txt` 并挂载 `method_generation` 子模块。
  - 新建 `methods/method_generation` 模块目录与构建脚本（Qt QML Module）。
  - 新建插件骨架：`src/Plugin.h`、`src/Plugin.cpp`。
  - 新建 QML 骨架：`qml/MainView.qml`、`qml/components/ModulePanel.qml`。
  - 完成 `method_generation` 目标编译验证通过。

- **关键决策与方案**:
  - 采用与 `report_generation` 同构的最小骨架，先保证模块可编译可加载，再承载后续业务逻辑。

- **涉及技术**:
  - C++17、Qt6（Core/Gui/Qml/Quick/QuickControls2/Svg）、CMake、QML 模块化。

- **本次改动文件**:
  - 新增：`methods/CMakeLists.txt`
  - 新增：`methods/method_generation/CMakeLists.txt`
  - 新增：`methods/method_generation/src/Plugin.h`
  - 新增：`methods/method_generation/src/Plugin.cpp`
  - 新增：`methods/method_generation/qml/MainView.qml`
  - 新增：`methods/method_generation/qml/components/ModulePanel.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（method_generation 重命名为 method_management）

- **主要目的**:
  - 将 `methods/method_generation` 按命名决策调整为 `methods/method_management`。

- **关键完成项**:
  - 目录重命名：`methods/method_generation` -> `methods/method_management`。
  - 更新 `methods/CMakeLists.txt` 子目录引用为 `method_management`。
  - 更新模块构建名与工程名：`method_generation` -> `method_management`。
  - 更新 QML URI：`Ms.MethodGeneration` -> `Ms.MethodManagement`。
  - 更新插件类名：`MethodGenerationPlugin` -> `MethodManagementPlugin`。
  - 更新主视图文案：`方法生成` -> `方法管理`。
  - 编译验证通过，产物为 `libmethod_management.dylib`。

- **关键决策与方案**:
  - 保持模块结构不变，仅做一致性重命名，降低对现有工程集成的影响。

- **涉及技术**:
  - CMake 目标重命名、Qt QML Module URI 调整、C++ 类名重命名。

- **本次改动文件**:
  - 修改：`methods/CMakeLists.txt`
  - 修改：`methods/method_management/CMakeLists.txt`
  - 修改：`methods/method_management/src/Plugin.h`
  - 修改：`methods/method_management/src/Plugin.cpp`
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（method_management 架构不一致修复）

- **主要目的**:
  - 修复 `method_managementplugin` 链接时报 `x86_64` 与 `arm64` 架构不一致导致的 `qml_register_types_Ms_MethodManagement` 未定义符号。

- **关键完成项**:
  - 重新补齐 `methods/CMakeLists.txt`（用于主工程 `add_subdirectory(methods)`）。
  - 强制以 `arm64` 重新配置构建目录并重编 `method_management` 与 `method_managementplugin`。
  - 验证两份产物均为 `arm64`：
    - `bin/libmethod_management.dylib`
    - `methods/method_management/Ms/MethodManagement/libmethod_managementplugin.dylib`

- **关键决策与方案**:
  - 采用“同架构重新配置 + 目标重编”而非全量清空重建，尽量缩短修复时间并保证问题闭环。

- **涉及技术**:
  - CMake（`CMAKE_OSX_ARCHITECTURES`）、macOS `lipo` 架构校验、Qt QML 插件链接流程。

- **本次改动文件**:
  - 修改：`methods/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-27 本次会话（method_management 按 tables.sql 落地数据库层）

- **主要目的**:
  - 基于 `tables.sql` 中方法域表结构（`ec_method` 到 `v_method_param_detail`），在 `method_management` 模块内实现可初始化的数据库访问层。

- **关键完成项**:
  - 新增数据库抽象分层：`DatabaseConnectionConfig`、`IDatabaseBackend`、`SqliteDatabaseBackend`、`DatabaseBackendFactory`。
  - 新增 `MethodManagementDatabase`，封装 SQLite 打开、schema 初始化、错误反馈。
  - 在 schema 初始化中落地：
    - 10 张方法域/任务域表（`ec_method`、`ec_param_def`、`ec_method_param`、`ec_param_option`、`ec_method_rule`、`ec_method_note`、`ec_method_preset`、`ec_method_preset_value`、`exp_task`、`exp_task_param_value`）。
    - 对应索引、`gmt_modified` 自动更新时间触发器、逻辑删除视图 `v_*` 以及 `v_method_param_detail` 联合视图。
  - 在 `MethodManagementPlugin` 中接入启动初始化：自动创建 `db/method_management.db` 并执行 schema。
  - `CMakeLists.txt` 接入新增源码并链接 `Qt6::Sql`。
  - 修复 `unique_ptr<MethodManagementDatabase>` 前置声明导致的不完整类型析构错误（显式析构函数定义）。

- **关键决策与方案**:
  - 采用与现有模块一致的“业务依赖抽象接口、后端由工厂选择”的方式，避免业务层直接耦合具体数据库实现。
  - 以模块自持数据库文件方式初始化，保证插件加载即具备完整方法域元数据存储能力。

- **涉及技术**:
  - C++17、Qt6 Sql（`QSqlDatabase`/`QSqlQuery`）、SQLite、CMake、QML 插件初始化流程。

- **本次改动文件**:
  - 新增：`methods/method_management/src/db/DatabaseConnectionConfig.h`
  - 新增：`methods/method_management/src/db/DatabaseBackendFactory.h`
  - 新增：`methods/method_management/src/db/DatabaseBackendFactory.cpp`
  - 新增：`methods/method_management/src/db/MethodManagementDatabase.h`
  - 新增：`methods/method_management/src/db/MethodManagementDatabase.cpp`
  - 新增：`methods/method_management/src/db/backends/IDatabaseBackend.h`
  - 新增：`methods/method_management/src/db/backends/SqliteDatabaseBackend.h`
  - 新增：`methods/method_management/src/db/backends/SqliteDatabaseBackend.cpp`
  - 修改：`methods/method_management/CMakeLists.txt`
  - 修改：`methods/method_management/src/Plugin.h`
  - 修改：`methods/method_management/src/Plugin.cpp`
  - 修改：`README.md`

### 2026-03-27 本次会话（method_management.db 未生成排查）

- **主要目的**:
  - 解决 `method_management.db` 未看到文件的问题。

- **关键完成项**:
  - 定位根因：数据库初始化写在 `MethodManagementPlugin` 构造中，但此前未被 QML 实例化，初始化逻辑未触发。
  - 将 `MethodManagementPlugin` 标记为 `QML_ELEMENT`，使其可在 QML 中创建。
  - 在 `methods/method_management/qml/MainView.qml` 增加一次 `MethodManagementPlugin` 实例化，作为数据库初始化引导。
  - 完成 `method_management` 目标编译验证通过。

- **关键决策与方案**:
  - 采用“页面加载即实例化一次”的轻量方式触发建库，避免引入额外生命周期管理复杂度。

- **涉及技术**:
  - Qt/QML（`QML_ELEMENT`、组件实例化）、SQLite 初始化触发时机。

- **本次改动文件**:
  - 修改：`methods/method_management/src/Plugin.h`
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（顶部菜单接入方法管理）

- **主要目的**:
  - 在主界面顶部菜单增加“方法管理”入口，并通过页面加载触发方法管理数据库初始化。

- **关键完成项**:
  - 更新 `navigation.json`：将“方法管理（viewIndex=11）”加入 `topTabs`、`sideItems`、`secondaryMenuGroups`。
  - 更新 `Main.qml`：
    - 增加 `Ms.MethodManagement` 模块导入；
    - 增加 `viewIndex <-> route` 映射：`builtin:method_management` <-> `11`；
    - 在 `viewStack` 增加 `MethodManagement.MainView` 页面项。
  - 更新 `NavigationConfig.cpp` 默认导航：补齐“方法管理”默认项（避免缺配置时丢菜单）。
  - 编译验证通过：`qt-base-core` 与方法模块目标可构建。

- **关键决策与方案**:
  - 保持“配置优先 + 默认兜底”导航策略，同时保证方法管理入口在两条路径中都可达。

- **涉及技术**:
  - Qt/QML 导航映射、StackLayout 页面路由、配置化菜单模型。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/config/navigation.json`
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`qt_commons/qt-base/framework/src/navigation/NavigationConfig.cpp`
  - 修改：`README.md`

### 2026-03-27 本次会话（Ms.MethodManagement 模块部署修复）

- **主要目的**:
  - 修复运行时报错 `module "Ms.MethodManagement" is not installed`。

- **关键完成项**:
  - 在 `methods/method_management/CMakeLists.txt` 增加 `method_managementplugin` 的 `POST_BUILD` 拷贝动作。
  - 将模块输出目录 `${CMAKE_CURRENT_BINARY_DIR}/Ms` 同步拷贝到运行目录 `${CMAKE_BINARY_DIR}/bin/Ms`。
  - 重新构建 `method_managementplugin`，确认 `bin/Ms/MethodManagement` 下已包含 `qmldir`、插件库和 QML 文件。

- **关键决策与方案**:
  - 采用与现有模块一致的“构建后部署到 bin/Ms”策略，确保主程序运行时 `import Ms.*` 可解析。

- **涉及技术**:
  - CMake `add_custom_command(POST_BUILD)`、Qt QML 模块部署路径。

- **本次改动文件**:
  - 修改：`methods/method_management/CMakeLists.txt`
  - 修改：`README.md`

### 2026-03-27 本次会话（方法管理动态表单与校验实现）

- **主要目的**:
  - 基于 `tables.sql` 的方法域表结构，在 `method_management` 中实现“左侧方法列表 + 右侧动态参数配置 + 校验规则”。

- **关键完成项**:
  - 扩展 `MethodManagementDatabase`：
    - 新增方法列表查询 `loadMethodList()`。
    - 新增方法参数查询 `loadMethodParams()`（含参数枚举选项）。
    - 新增参数校验入口 `validateMethodConfig()`（必填、范围、正则、方法规则）。
    - 增加演示初始化数据 `seedDemoData()`，确保首次可见可测。
  - 扩展 `MethodManagementPlugin`：
    - 暴露 `Q_INVOKABLE`：`methodList()`、`methodParams()`、`validateConfig()`，供 QML 直接调用。
  - 重构 `qml/MainView.qml`：
    - 左侧 `ListView` 展示方法列表；
    - 右侧按数据库参数元数据动态渲染输入控件（输入框/下拉/开关）；
    - 实时维护参数值，点击“校验参数”显示规则校验结果。

- **关键决策与方案**:
  - 采用“数据库元数据驱动 UI”方式，尽量减少 QML 硬编码，后续新增方法/参数主要通过库配置生效。
  - 校验策略分层：先按参数定义校验（required/range/regex），再执行方法规则表达式（当前支持 `custom` 简单比较表达式）。

- **涉及技术**:
  - Qt6/QML 动态表单、`QVariantList/QVariantMap` 数据桥接、SQLite 查询与规则校验。

- **本次改动文件**:
  - 修改：`methods/method_management/src/db/MethodManagementDatabase.h`
  - 修改：`methods/method_management/src/db/MethodManagementDatabase.cpp`
  - 修改：`methods/method_management/src/Plugin.h`
  - 修改：`methods/method_management/src/Plugin.cpp`
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（参数分组折叠面板与同行布局优化）

- **主要目的**:
  - 将右侧参数区按 `tab_name/group_name` 分组展示为可折叠面板，并把标签与组件改为同一行左右布局；输入框占位默认显示区间范围。

- **关键完成项**:
  - 在 `MainView.qml` 中新增参数分组模型 `paramGroups` 与 `rebuildGroups()`。
  - 按 `tab_name/group_name` 构建分组标题，并在 UI 中实现每组折叠/展开。
  - 参数项改为单行布局：左侧标签区（名称/必填/单位），右侧控件区（输入框/下拉/开关）。
  - 新增 `rangePlaceholder()`：优先使用数据库 `placeholder_text`，否则自动根据 `method_min/max`（回退 `standard_min/max`）生成范围提示。
  - 参数刷新时同步重建分组，保持动态联动。

- **关键决策与方案**:
  - 采用“数据分组 + 视图折叠”而非静态分页，便于后续扩展更多分组与参数数量。

- **涉及技术**:
  - Qt/QML（`Repeater` 嵌套、动态模型分组、折叠面板交互、表单布局优化）。

- **本次改动文件**:
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（登录窗口改为上层可配置）

- **主要目的**:
  - 将 `qt-base` 登录窗口改为可由上层控制显示/隐藏；当配置为免登录时，默认以 `admin`（管理员）进入系统。

- **关键完成项**:
  - 在 `DatabaseManager` 增加 `loginWithoutPassword(username)`，用于上层免登录模式下直接建立会话。
  - 在 `main.cpp` 增加上层控制入口：
    - 环境变量：`QTBASE_REQUIRE_LOGIN=0/false/no/off` 关闭登录；
    - 启动参数：`--no-login` 或 `--skip-login` 关闭登录。
  - 启动时若关闭登录，自动尝试 `admin` 会话；失败则回退到登录页，保证可用性。
  - 在 `Main.qml` 调整流程状态机：
    - 欢迎页结束后根据配置决定进入登录页或主界面；
    - 登出/空闲超时在免登录模式下自动回到 `admin` 会话而非显示登录页。

- **关键决策与方案**:
  - 采用“上层指令优先，失败自动回退”的策略，既满足可配置登录，又避免因管理员账号异常导致无法进入系统。

- **涉及技术**:
  - Qt/C++（QML Context Property、会话管理）、QML 流程状态控制、SQLite 用户会话复用。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/src/db/DatabaseManager.h`
  - 修改：`qt_commons/qt-base/framework/src/db/AuthSession.cpp`
  - 修改：`qt_commons/qt-base/framework/src/main.cpp`
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（登录开关接入上层配置与 IPC）

- **主要目的**:
  - 将 `qt-base` 登录开关进一步接入上层现有配置文件与 daemon IPC 指令通道。

- **关键完成项**:
  - 配置文件接入：
    - 在 `brand-config.json` 的 `login` 节点新增 `requireLogin` 字段；
    - `BrandConfig` 新增 `loginRequired` 属性并完成 JSON 解析。
  - 子进程主链路接入（`qt-daemon`）：
    - 在 `ChildProcessRunner` 的 `qtbase` 启动流程中读取 `brandConfig.loginRequired`；
    - 当 `requireLogin=false` 时自动建立 `admin` 会话，并通过 `appLoginRequired` 注入 QML。
  - IPC 指令接入：
    - `DaemonIpcServer` 新增向指定子进程发送控制指令能力；
    - `Supervisor` 新增 `setProcessLoginRequired(processName, required)`，可向目标进程下发 `setLoginRequired`；
    - `ChildProcessRunner` 支持接收并应用该指令，动态更新 `qt-base` 登录策略。
  - QML 侧联动：
    - `Main.qml` 的 `loginRequired` 改为可动态更新；
    - 新增免登录场景下自动恢复 `admin` 会话并进入主界面的逻辑。

- **关键决策与方案**:
  - 采用“配置默认 + IPC 可覆盖”的双通道策略，既支持静态部署配置，也支持上层运行时控制。

- **涉及技术**:
  - Qt/QML 上下文注入、QLocalSocket IPC 指令分发、登录流程状态机联动。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/src/welcome/BrandConfig.h`
  - 修改：`qt_commons/qt-base/framework/src/welcome/BrandConfig.cpp`
  - 修改：`qt_commons/qt-base/config/brand-config.json`
  - 修改：`qt_commons/qt-base/framework/src/db/DatabaseManager.h`
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`qt_commons/qt-base/framework/src/main.cpp`
  - 修改：`qt_commons/qt-daemon/child/ChildProcessRunner.h`
  - 修改：`qt_commons/qt-daemon/child/ChildProcessRunner.cpp`
  - 修改：`qt_commons/qt-daemon/ipc/DaemonIpcServer.h`
  - 修改：`qt_commons/qt-daemon/ipc/DaemonIpcServer.cpp`
  - 修改：`qt_commons/qt-daemon/supervisor/Supervisor.h`
  - 修改：`qt_commons/qt-daemon/supervisor/Supervisor.cpp`
  - 修改：`README.md`

### 2026-03-27 本次会话（方法参数标签与占位符格式优化）

- **主要目的**:
  - 按参考图优化方法参数区展示：标签中间不留空格，输入框占位符默认显示最小值到最大值。

- **关键完成项**:
  - 参数标签改为紧凑格式：`参数名(单位)`，去掉标签内部空隙。
  - 占位符规则改为范围直显：
    - 双边范围：`min-max`
    - 单边范围：`>=min` 或 `<=max`
  - 分组标题由 `tab / group` 改为 `tab/group`，去掉中间空格。

- **关键决策与方案**:
  - 占位符不再优先显示自定义文案，统一以数据库最小/最大范围为主，保证界面一致性。

- **涉及技术**:
  - Qt/QML 文本拼接与占位符生成函数、动态参数表单布局。

- **本次改动文件**:
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（标签与必输标记无空隙）

- **主要目的**:
  - 进一步收紧参数标签显示，确保“标签内部无空格”，且“必输星号与标签之间无空隙”。

- **关键完成项**:
  - 将参数行左侧标签合并为单个富文本 `Text`：
    - 显示顺序为 `参数名*`（必填时）再接单位；
    - 星号使用红色内联样式，且与标签文字紧贴。
  - 移除独立星号 `Text` 节点，避免布局宽度造成视觉空隙。

- **关键决策与方案**:
  - 采用 `RichText` 内联星号而非单独控件，保证“紧贴显示”在不同分辨率下一致。

- **涉及技术**:
  - Qt/QML `Text.RichText`、动态字符串拼接与表单行布局优化。

- **本次改动文件**:
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-03-27 本次会话（必输星号位置调整为单位后）

- **主要目的**:
  - 将参数标签中的必输星号位置调整为单位后显示，例如 `初始电位(V)*`。

- **关键完成项**:
  - 参数标签文本改为单个富文本拼接：`参数名 + 单位 + 星号`。
  - 移除独立星号控件，确保星号与单位紧贴且无额外间距。

- **关键决策与方案**:
  - 继续采用 `RichText` 内联星号，保持颜色样式并避免布局间隙。

- **涉及技术**:
  - Qt/QML `Text.RichText` 文本拼接与标签布局精简。

- **本次改动文件**:
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-04-02 本次会话（Workstation 协议自测与 DataRequest 对齐）

- **主要目的**:
  - 按此前「加密 + 真机」测试清单，在工程内落实可自动执行的验证；修复与 `workstation_.proto` 不一致的 `DataRequest` 字段用法。

- **关键完成项**:
  - `makeDataRequest` 仅设置 `DataRequest.length`（proto 无 `start` 字段；`readData(start, …)` 的 `start` 仍保留在 API 中但不再写入报文）。
  - 新增无真机可执行程序 `ec_workstation_selftest`：默认密钥下加密封装往返、错误密钥负例、`feed` 拆包、DataRequest 长度字段校验；根目录 `enable_testing()` 并注册 `ctest -R ec_workstation_selftest`。
  - 构建说明：若本机同时存在 Anaconda 与 Homebrew，配置时需避免选到架构不匹配的 `libprotobuf`（例如使用 `-DCMAKE_IGNORE_PREFIX_PATH=/opt/anaconda3` 并优先 Homebrew 前缀）。

- **涉及技术**:
  - Qt6、Protobuf C++、`OpenSSL::Crypto`（AES-128-CBC）、CMake `add_test`。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/workstation/WorkstationProtocolClient.cpp`
  - 新增：`instruments/equipment_connection/tests/ec_workstation_selftest.cpp`
  - 修改：`instruments/equipment_connection/CMakeLists.txt`
  - 修改：`CMakeLists.txt`（`enable_testing`）
  - 修改：`README.md`

### 2026-04-02 本次会话（下位机联调 UI 与传输重连）

- **主要目的**:
  - 在设备联通模块中贯通 Workstation 协议与共享 CAN/TCP 传输，支持清单 C（断线/重连）、D1–D6 及长时间压测。

- **关键完成项**:
  - `WorkstationService::openSession` 在 transport 已打开时不再重复 `init`；新增 `detachTransport()` 供插件 shutdown 时解绑而不误关底层（与 `EquipmentPluginLoader` 共用传输）。
  - `EquipmentPluginLoader`：`equipment.json` 可选 `allowEmptyPlugins`；新增 `reconnectTransport()`。
  - `EquipmentConnection` 暴露 `workstation*` QML 接口与 `workstationTrace` 日志信号；`MainView.qml` 增加联调面板（断开/重连/附着、版本/启停/读数/配置/命令、周期性 Version 压测）。
  - 默认 `config/equipment.json` 启用 `allowEmptyPlugins`，便于无子插件时仅测协议栈。

- **涉及技术**:
  - Qt6/QML、`WorkstationService`、`ITransport`。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/workstation/WorkstationService.{h,cpp}`
  - 修改：`instruments/equipment_connection/src/EquipmentPluginLoader.{h,cpp}`
  - 修改：`instruments/equipment_connection/src/Plugin.{h,cpp}`
  - 修改：`instruments/equipment_connection/qml/MainView.qml`
  - 修改：`instruments/equipment_connection/config/equipment.json`
  - 修改：`README.md`

### 2026-04-02 本次会话（host-daemon 启动崩溃：UniqueConnection + lambda）

- **主要目的**:
  - 修复 `EquipmentConnection::doInit` 中 `QObject::connect` 触发 `qt_assert_x` 导致 `host-daemon` 在加载设备联通 QML 时 `SIGABRT`。

- **关键决策与方案**:
  - Qt 不支持对 **lambda** 使用 `Qt::UniqueConnection`（仅适用于成员函数指针等）；调试版会在 `connect` 内断言失败。
  - 将 `ITransport::readyRead` 的处理改为私有槽 `onTransportReadyRead`，并保留 `disconnect` + `UniqueConnection` 到槽，避免重复连接。

- **涉及技术**:
  - Qt6 `QObject::connect`、`Qt::UniqueConnection`。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/Plugin.{h,cpp}`
  - 修改：`README.md`

### 2026-04-02 本次会话（bindWorkstationSignals：UniqueConnection + lambda）

- **问题**:
  - `setupWorkstationSession` 内 `bindWorkstationSignals` 对 `WorkstationService` 多路信号使用 **lambda + `Qt::UniqueConnection`**，调试版同样在 `connect` 中断言崩溃。

- **方案**:
  - 为每路信号增加私有槽（`onWorkstationRequestFinished` 等），原 lambda 逻辑迁入槽；
  - `bindWorkstationSignals` 改为 **`EquipmentConnection` 私有成员函数**（在类外无法对私有槽取成员指针，无法 `disconnect`/PMF）；
  - 每路先 `disconnect` 再 `connect(..., UniqueConnection)` 到对应槽。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/Plugin.{h,cpp}`
  - 修改：`README.md`

### 2026-04-02 本次会话（Workstation 心跳窗口与 HDLC 接收诊断）

- **主要目的**:
  - 在设备联通界面增加“心跳/接收诊断”可视化，并定位下位机按 1s 推送但上位机无法解帧的问题。

- **关键完成项**:
  - `WorkstationService` 增加 `LinkHeartBeat(13)` 分支与解码诊断输出（`[WS RX]` / `[WS RX bytes]`）。
  - TCP 接收侧增加源头诊断落盘（`ms_equipment_connection_<PID>.log`），用于确认真实下行字节特征（`0x7E`）。
  - 增加 `rawBytesReceived` 原始字节流透传链路（`CANTcpBackend -> CANManager -> CanManagerTransport -> WorkstationService`），避免 13 字节窗口切片导致 “no complete HDLC frame”。
  - QML：心跳窗口仅保留统计次数，并内置 `ScrollView` 展示接收诊断；联调日志区不再显示诊断刷屏内容。

- **涉及技术**:
  - Qt/QML、QtNetwork `QTcpSocket`、Workstation HDLC 解帧、信号透传。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/workstation/WorkstationService.cpp`
  - 修改：`instruments/equipment_connection/src/can/{CANTcpBackend.h,CANTcpBackend.cpp,CANManager.h,CANManager.cpp}`
  - 修改：`instruments/equipment_connection/src/architecture/CanManagerTransport.cpp`
  - 修改：`instruments/equipment_connection/qml/MainView.qml`
  - 修改：`README.md`

### 2026-04-03 本次会话（CV 方法参数下发打通与纠正）

- **主要目的**:
  - 参考 `workstation/Tools/pyWorkshop/WorkStation/Workstation.py` 的 `configCV`，在 `method_management` 与 `equipment_connection` 增加 CV 方法参数下发能力，并补齐/修正 CV 参数定义。

- **关键完成项**:
  - `method_management` 新增参数生成入口：`generateMethodParams(methodId, inputValues)`，按方法参数元数据输出可下发参数（默认值回填、类型转换、枚举合法性检查、复用原有校验规则）。
  - 修正并补齐 `CV` 演示参数定义（数据库 seed）：
    - 新增：`high_e`、`low_e`、`scan_dir`、`segments`、`sample_interval`、`quiet_time`、`sensitivity`、`auto_sensitivity`、`enable_final_e`、`aux_signal`。
    - 修正：将不匹配的 `cycles`/`current_range` 调整为下位机 `Cv` 协议字段对应的 `segments`/`sensitivity`（同时保留设备侧兼容映射）。
  - `equipment_connection` 新增 Workstation CV 下发接口：`workstationApplyCvConfig(cvParams, timeoutMs)`，内部构造 `Workstation::ConfigureMessage(mode=MODE_CV)` 并通过 `WorkstationService::applyConfigure()` 发送。
  - 设备侧增加参数兼容映射，支持同一份参数字典中别名键：
    - `segments` 与 `cycles` 兼容；
    - `sensitivity` 与 `current_range` 兼容；
    - `scan_dir`/布尔值/数值字符串自动转换。

- **关键决策与方案**:
  - 采用“方法侧先生成标准参数 + 设备侧按协议打包下发”的分层，避免 UI/调用方重复拼字段。
  - 设备侧默认值与容错映射对齐 Python 参考实现，保证老参数名在迁移期间仍可用。

- **涉及技术**:
  - Qt6/C++17、QVariantMap 参数规范化、SQLite seed 元数据、Workstation protobuf `ConfigureMessage/Cv` 下发。

- **本次改动文件**:
  - 修改：`methods/method_management/src/db/MethodManagementDatabase.h`
  - 修改：`methods/method_management/src/db/MethodManagementDatabase.cpp`
  - 修改：`methods/method_management/src/Plugin.h`
  - 修改：`methods/method_management/src/Plugin.cpp`
  - 修改：`instruments/equipment_connection/src/Plugin.h`
  - 修改：`instruments/equipment_connection/src/Plugin.cpp`
  - 修改：`README.md`

### 2026-04-03 本次会话（方法管理下发 CV 的原始命令与响应可视化）

- **主要目的**:
  - 支持从方法管理页面下发 CV 参数后，在设备联通日志窗口显示对应请求的原始命令与响应结果（并关联请求 ID）。

- **关键完成项**:
  - 在 `EquipmentConnection` 增加按请求 ID 缓存原始请求报文调试串（`ShortDebugString`）的映射。
  - 在 `workstationApplyCvConfig()` 发送配置时，构建完整 `TypeSetConfigureRequest` 消息并记录原始命令到请求 ID。
  - 在 `onWorkstationRequestFinished()` 中输出：
    - `RawRequest[ID]: ...`（原始命令）
    - `OK/FAIL [ID] ...`（原有结果）
    - `RawResponse[ID]: ok=... result=...`（响应结果摘要）
  - 复用现有 `workstationTrace -> qml/MainView.qml` 日志框链路，因此 `instruments/equipment_connection/qml/MainView.qml` 的 361-379 区域可直接看到命令与响应，无需额外 UI 结构改动。

- **关键决策与方案**:
  - 采用“请求 ID 关联原始命令与响应”的方式，确保日志可追踪同一笔下发事务。
  - 保持日志展示走现有通道，最小化 UI 改动风险。

- **涉及技术**:
  - Qt6/C++17、QHash 请求关联、Workstation protobuf `ShortDebugString` 调试可视化。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/Plugin.h`
  - 修改：`instruments/equipment_connection/src/Plugin.cpp`
  - 修改：`README.md`

### 2026-04-03 本次会话（方法管理复用当前已连接会话下发）

- **主要目的**:
  - 修复“方法管理一键下发 CV 时新建连接导致远端断开”的问题，确保参数通过当前已建立的设备连接下发。

- **关键完成项**:
  - 在设备联通页将 `EquipmentConnection` 实例标记为全局可检索对象：`objectName = globalEquipmentConn`。
  - 方法管理页移除本地新建 `EquipmentConnection` 的逻辑，改为在当前窗口对象树中查找并复用 `globalEquipmentConn`。
  - 一键下发前增加连接实例检测与兜底提示；若未找到已连接实例，提示先打开设备联通并建立连接。

- **关键决策与方案**:
  - 采用“复用现有连接对象”而非“方法页独立初始化连接”，避免 TCP 双连接竞争导致 `RemoteHostClosedError`。

- **涉及技术**:
  - Qt/QML 对象树遍历、跨页面实例复用、Workstation 下发链路复用。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/qml/MainView.qml`
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-04-03 本次会话（方法管理跨进程下发 CV）

- **主要目的**:
  - 修复“设备联通已连接但方法管理一键下发失败”的跨进程问题（`equipment_connection` 运行在 `mshost-device` 子进程，`method_management` 在 `qtbase` 主界面进程）。

- **关键完成项**:
  - 在 `qt-base` 的 `DaemonShutdownIpc` 增加 `requestWorkstationApplyCvConfig(cvParams, timeoutMs)`，通过本地 IPC 向 daemon 发送 `applyCvConfig` 控制命令，并返回上层请求 ID。
  - 在 `DaemonIpcServer::handleControlRequest()` 增加“非生命周期控制命令转发”逻辑：当 payload 指定 `process` 且命令非 start/stop/restart/status 时，直接转发到目标子进程。
  - 在 `ChildProcessRunner::onDaemonIpcMessage()` 增加 `applyCvConfig` 处理：在设备子进程内查找 `globalEquipmentConn`，调用 `workstationApplyCvConfig()` 进行实际下发。
  - 更新 `method_management` 页面一键下发逻辑：优先走 `daemonShell.requestWorkstationApplyCvConfig(...)`（跨进程），同进程场景保留旧兜底。

- **关键决策与方案**:
  - 采用“主进程发命令 -> daemon 转发 -> 设备进程执行”的路径，确保参数下发发生在当前真实已连接会话所在进程内，避免新建连接导致的远端断开。

- **涉及技术**:
  - Qt 本地 IPC（QLocalSocket）、daemon 控制消息转发、跨进程 QObject 方法调用调度（目标进程内）。

- **本次改动文件**:
  - 修改：`qt_commons/qt-base/framework/src/shell/DaemonShutdownIpc.h`
  - 修改：`qt_commons/qt-base/framework/src/shell/DaemonShutdownIpc.cpp`
  - 修改：`qt_commons/qt-daemon/ipc/DaemonIpcServer.cpp`
  - 修改：`qt_commons/qt-daemon/child/ChildProcessRunner.cpp`
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-04-03 本次会话（CV 下发后自动回读 37 并回写 UI）

- **主要目的**:
  - 实现 CV 参数下发后自动执行 `TypeGetConfigureRequest(36)`，以 `TypeGetConfigureResponse(37)` 为准回写界面，并输出参数变化日志。

- **关键完成项**:
  - 在 `EquipmentConnection` 内增加 CV 回读对比状态管理：
    - 记录下发期望参数（按 set 请求 ID）；
    - `SetConfigure` 成功后自动发起 `GetConfigure(36)`；
    - 收到 `GetConfigureResponse(37)` 后与期望参数逐项对比，输出差异日志。
  - 新增“以 37 回读结果为准”的跨进程结果上报：
    - 设备进程向 daemon 发送 `applyCvConfigResult`（含 `actualParams` 与 `diffs`）；
    - daemon 转发给 primary；
    - primary 将结果写入 `Main.qml` 根属性（`workstationCvResultJson/workstationCvResultSeq`）。
  - 方法管理页新增结果订阅与 UI 回写：
    - 监听 `workstationCvResultSeq`；
    - 解析 `workstationCvResultJson`；
    - 用 `actualParams` 更新 `paramValues`，并展示差异信息。

- **关键决策与方案**:
  - 比对逻辑放在设备进程（真实会话所在进程）闭环执行，确保“下发结果判定”不受跨进程序列化影响。
  - 使用 daemon 现有 IPC 转发链路传回 `actualParams/diffs`，最小改动打通“设备回读 -> 方法页回写”。

- **涉及技术**:
  - Qt6/C++17、Workstation protobuf、QLocalSocket IPC、QML 跨页面状态回写。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/Plugin.h`
  - 修改：`instruments/equipment_connection/src/Plugin.cpp`
  - 修改：`qt_commons/qt-daemon/child/ChildProcessRunner.cpp`
  - 修改：`qt_commons/qt-base/framework/qml/Main.qml`
  - 修改：`methods/method_management/qml/MainView.qml`
  - 修改：`README.md`

### 2026-04-07 本次会话（TypeGetConfigureResponse 完整 protobuf 日志）

- **主要目的**: 在收到 `TypeGetConfigureResponse`（37）时打印整条解码后的 `Workstation::Message` 文本，便于对照下位机回读配置。

- **关键完成项**: 在 `WorkstationService::dispatchIncomingMessage` 的 `TypeGetConfigureResponse` 分支中，通过 `logReceived` 输出 `message.ShortDebugString()`，前缀为 `TypeGetConfigureResponse(full):`。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/workstation/WorkstationService.cpp`
  - 修改：`README.md`

### 2026-04-14 本次会话（Workstation 高频模式便捷配置 API 落地）

- **主要目的**:
  - 按“高频模式优先”策略，为设备联通侧补齐 `CV/LSV/CA/IT` 便捷配置入口，并保持低频模式继续走 `applyConfigure` 兜底。

- **关键完成项**:
  - 在 `EquipmentConnection` 新增 `workstationApplyLsvConfig()`、`workstationApplyCaConfig()`、`workstationApplyItConfig()`，并保留 `workstationApplyCvConfig()` 为主入口。
  - 为 `CV/LSV/CA/IT` 新增统一参数校验逻辑（数值有限性、范围、关键约束），校验失败输出统一格式错误文本，便于 UI 直接展示。
  - 新增 oneof 安全处理：下发前统一清理 `ConfigureMessage` 各模式 payload，再设置目标模式字段，避免模式切换时携带残留字段。
  - 新增与 Python 对齐的链接抢占配置注入：通过 `EquipmentPluginLoader::tcpRemoteHost()` 作为 identity，`WorkstationService` 支持 `LinkHostResponse -> LinkConnectRequest` 策略开关与地址比较。
  - 完成 `equipment_connection` 子工程编译验证，确保新增接口与 protobuf 字段映射可用。

- **关键决策与方案**:
  - 采用“`applyConfigure` 作为底座 + 高频模式便捷 API 分步补齐”的分层方案，避免 UI 直接长期拼 proto 字段。
  - 统一错误文本由 C++ 生成，前端只负责展示，减少 QML 层重复校验逻辑。

- **涉及技术**:
  - Qt6/C++17、QVariantMap 参数解析、protobuf `ConfigureMessage` oneof 安全构建、Workstation 协议消息封装与会话策略对齐。

- **本次改动文件**:
  - 修改：`instruments/equipment_connection/src/Plugin.h`
  - 修改：`instruments/equipment_connection/src/Plugin.cpp`
  - 修改：`instruments/equipment_connection/src/EquipmentPluginLoader.h`
  - 修改：`instruments/equipment_connection/src/workstation/WorkstationService.h`
  - 修改：`instruments/equipment_connection/src/workstation/WorkstationService.cpp`
  - 修改：`README.md`

