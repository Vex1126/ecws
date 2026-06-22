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

## 平台依赖（Bentchtop L0/L1，替代 `qt_commons`）

壳层源码已内聚到 `src/platform/`（`qt-log`、`qml-benchtop`、`qt-base`、`qt-daemon`、可选 `qt-license-client`），不再依赖 gitignore 的 `qt_commons/` 目录。

| 外部包 | 仓库 | CMake 入口 | 用途 |
|--------|------|------------|------|
| BentchtopCore (L0) | `MSPlatformCore` | `find_package` → `Bentchtop::Core` | 模块契约、日志/存储/通信 |
| BentchtopPlatform (L1) | `MSCommonSuite` | `find_package` → `Bentchtop::Platform` | 公共业务模块 + `qml/Bentchtop` |

**本地开发：**

1. 复制 `.local.env.example` → `.local.env`，设置 `BENTCHTOP_PREFIX`（及可选 `BENTCHTOP_CORE_DIR` / `BENTCHTOP_PLATFORM_DIR`）。
2. `python run.py` 会在 configure 前自动 ensure L0/L1 安装包（已存在则跳过）。
3. 关闭平台包链接：`MS_EC_USE_BENTCHTOP_PACKAGES=OFF`（仅编译 `src/platform` 壳层，行为与迁移前一致）。

QML 仍使用 `import qtbase` + `import QmlBenchtop 1.0`，UI 与迁移前一致；L1 的 `Bentchtop.*` QML 随构建部署到 `bin/qml/Bentchtop/` 供后续 C++ 服务接入。

## ~~`qt_commons` 依赖与分支~~（已弃用）

以下为历史记录（2026-05-26）。公共包已迁入 `src/platform/`，平台能力改由 Bentchtop L0/L1 预编译包提供：

| 包名 | 用途 | 是否已在主工程接入 | 当前分支 | 跟踪远端 |
|---|---|---|---|---|
| `qt-log` | 日志基础能力 | 是（`src/platform/qt-log`） | — | — |
| `qml-benchtop` | 通用 QML 组件库 | 是（`src/platform/qml-benchtop`） | — | — |
| `qt-base` | 基础 UI/框架模块 | 是（`src/platform/qt-base`） | — | — |
| `qt-daemon` | 守护与子进程调度 | 是（`src/platform/qt-daemon`） | — | — |
| `qt-license-client` | 许可证客户端（按 OpenSSL 条件启用） | 条件接入 | — | — |
| `qt-algorithms` | 算法公共模块 | 否 | — | — |
| `qt-ime` | 输入法相关能力 | 否 | — | — |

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

---

## Session Summary（2026-06-22）

**目的：** 引入 MSPlatformCore / MSCommonSuite（Bentchtop L0/L1），弃用 `qt_commons` 外部依赖，保持 ec-host 壳层 UI 与行为不变。

**完成项：**
- 确认 `src/platform/` 已内聚原 `qt_commons` 包（qt-log、qml-benchtop、qt-base、qt-daemon）。
- 根 `CMakeLists.txt` 改为 `add_subdirectory(src/platform)`，移除 `qt_commons/` 与 `qt-algorithms` 引用。
- 新增 `scripts/bentchtop_packages.py`：configure 前自动 ensure L0/L1 安装前缀（参考 ms-workstation）。
- 更新 `scripts/build.py`：双 prefix（core + platform）注入 CMake；支持 `EC_HOST_REINSTALL_BENTCHTOP`。
- 扩展 `cmake/EcHostDeployBentchtop.cmake`：对齐 ms-workstation 部署 L0/L1 DLL 与 `qml/Bentchtop`。
- 更新 `.local.env.example`、`run.py` 帮助与 README 平台依赖说明；`.gitignore` 忽略 `@` 引用占位目录。

**验证：** `build-mingw65-Debug` 配置通过（BentchtopPlatform 0.1.0）；`bin/` 已部署 L0/L1 DLL、`qml/Bentchtop`、`qt-base.dll`、`QmlBenchtop`；`python run.py` 可正常启动。

**决策：** Phase 1 保留 `import qtbase` + `QmlBenchtop`，L1 包仅 C++ 链接与运行时部署，不批量改 QML。

**涉及文件：** `CMakeLists.txt`、`src/platform/`、`scripts/bentchtop_packages.py`、`scripts/build.py`、`cmake/EcHostBentchtop.cmake`、`cmake/EcHostDeployBentchtop.cmake`、`.local.env.example`、`.gitignore`、`run.py`、`README.md`。

