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

## Windows 安装程序

生成离线安装包（Qt Installer Framework，备选 CPack NSIS）：

```powershell
powershell -File scripts/build-windows-installer.ps1
```

产物默认输出到 `dist/`。详见 [installer/README.md](installer/README.md)。

## `qt_commons` 依赖与分支

主工程依赖的公共包位于 `qt_commons/`。以下为当前开发环境中的分支绑定信息（更新时间：2026-05-26）：

| 包名 | 用途 | 是否已在主工程接入 | 当前分支 | 跟踪远端 |
|---|---|---|---|---|
| `qt-log` | 日志基础能力 | 是 | `main` | `origin/main` |
| `qml-benchtop` | 通用 QML 组件库 | 是 | `dev_xy` | `origin/dev_xy` |
| `qt-base` | 基础 UI/框架模块 | 是 | `dev_lhb` | `origin/dev_lhb` |
| `qt-daemon` | 守护与子进程调度 | 是 | `dev_lhb` | `origin/dev_lhb` |
| `qt-license-client` | 许可证客户端（按 OpenSSL 条件启用） | 条件接入 | `main` | `origin/main` |
| `qt-algorithms` | 算法公共模块 | 是 | `main` | `origin/main` |
| `qt-ime` | 输入法相关能力（当前顶层未接入） | 否 | `main` | `origin/main` |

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

