# QML 组件内部索引

**运行环境**：本仓库 **仅支持 Qt 6**（`find_package(Qt6 …)`），不在 Qt 5 下维护或测试。

本表与 `CMakeLists.txt` 中 `qt_add_qml_module` 的 `QML_FILES` 一一对应。`qml-components` 下按**组件库八类**（与侧栏 / `idLibCategory` 一致）分目录，不再使用旧版 `core` / `advanced` / `instrument` / `auxiliary` 四目录。

- `lib_input` 基础输入 · `lib_form` 表单与校验 · `lib_table` 表格与列表 · `lib_nav` 导航与结构  
- `lib_dialog` 弹层与状态 · `lib_data` 数据指标 · `lib_filter` 数据筛选与主题 · `lib_instrument` 仪器与流程

**是否展示** 指是否在 `demo-app/ComponentShowcase.qml` 中有独立演示卡片。

| 类型名 | 路径 | 是否展示 | 导入方式 |
|--------|------|:--------:|----------|
| (入口) | `demo-app/BenchtopApp.qml` | 否 | 可执行根窗口；类型名 `BenchtopApp`，`loadFromModule(..., "BenchtopApp")` |
| Card | `qml-components/lib_input/Card.qml` | 是 | `import QMLExample 1.0` |
| NumberBox | `qml-components/lib_input/NumberBox.qml` | 是 | 同上 |
| IconComponent | `qml-components/lib_input/IconComponent.qml` | 是 | 同上 |
| TextDisplay | `qml-components/lib_input/TextDisplay.qml` | 是 | 同上 |
| SwitchComponent | `qml-components/lib_input/SwitchComponent.qml` | 是 | 同上 |
| LabeledComboBox | `qml-components/lib_input/LabeledComboBox.qml` | 是 | 同上 |
| GroupBox | `qml-components/lib_input/GroupBox.qml` | 是 | 同上 |
| Expander | `qml-components/lib_input/Expander.qml` | 是 | 同上 |
| ScrollViewer | `qml-components/lib_input/ScrollViewer.qml` | 是 | 同上 |
| Snackbar | `qml-components/lib_input/Snackbar.qml` | 是 | 同上；阶段 B1 反馈 |
| SearchField | `qml-components/lib_input/SearchField.qml` | 是 | 同上；阶段 B3 输入 |
| UnitTextField | `qml-components/lib_form/UnitTextField.qml` | 是 | 同上；阶段 B3 输入 |
| DateTimeField | `qml-components/lib_form/DateTimeField.qml` | 是 | 同上；阶段 B3 输入 |
| FormErrorLine | `qml-components/lib_form/FormErrorLine.qml` | 是 | 同上；字段级错误文案行 |
| ValidationSummary | `qml-components/lib_form/ValidationSummary.qml` | 是 | 同上；表单级错误列表 |
| EmptyState | `qml-components/lib_dialog/EmptyState.qml` | 是 | 同上；阶段 B1 反馈 |
| LoadingOverlay | `qml-components/lib_nav/LoadingOverlay.qml` | 是 | 同上；阶段 B1 反馈 |
| ConnectionStatusBar | `qml-components/lib_nav/ConnectionStatusBar.qml` | 是 | 同上；仪器连接/会话状态条 |
| NavigationView | `qml-components/lib_nav/NavigationView.qml` | 是 | 同上 |
| BreadcrumbBar | `qml-components/lib_nav/BreadcrumbBar.qml` | 是 | 同上；阶段 B2 导航/结构 |
| PageHeader | `qml-components/lib_nav/PageHeader.qml` | 是 | 同上；阶段 B2 导航/结构 |
| AppDrawer | `qml-components/lib_nav/AppDrawer.qml` | 是 | 同上；阶段 B2 导航/结构 |
| TabbedStack | `qml-components/lib_nav/TabbedStack.qml` | 是 | 同上；阶段 B2 导航/结构 |
| Badge | `qml-components/lib_nav/Badge.qml` | 是 | 同上；阶段 B4 角标 |
| Pagination | `qml-components/lib_table/Pagination.qml` | 是 | 同上 |
| TableView | `qml-components/lib_table/TableView.qml` | 是 | 同上 |
| SimpleTreeView | `qml-components/lib_table/SimpleTreeView.qml` | 是 | 同上；阶段 B4 数据展示 |
| DescriptionList | `qml-components/lib_table/DescriptionList.qml` | 是 | 同上；阶段 B4 数据展示 |
| DigitalMeter | `qml-components/lib_data/DigitalMeter.qml` | 是 | 同上 |
| DataStatistics | `qml-components/lib_data/DataStatistics.qml` | 是 | 同上 |
| Dialog | `qml-components/lib_dialog/Dialog.qml` | 是 | 同上 |
| InfoBar | `qml-components/lib_dialog/InfoBar.qml` | 是 | 同上 |
| ProgressBar | `qml-components/lib_dialog/ProgressBar.qml` | 是 | 同上 |
| ContextMenu | `qml-components/lib_dialog/ContextMenu.qml` | 是 | 同上 |
| AppMessageBox | `qml-components/lib_dialog/AppMessageBox.qml` | 是 | 同上；阶段 B5 弹层 |
| ThemedInfoTip | `qml-components/lib_dialog/ThemedInfoTip.qml` | 是 | 同上；阶段 B5 弹层（ToolTip 封装） |
| RealTimeChart | `qml-components/lib_instrument/RealTimeChart.qml` | 是 | 同上；阶段 C1 双系列/游标/缩放平移 |
| MassSpectrumView | `qml-components/lib_instrument/MassSpectrumView.qml` | 是 | 同上；阶段 C1 质谱棒图 |
| PeakTable | `qml-components/lib_instrument/PeakTable.qml` | 是 | 同上；阶段 C2 峰表 |
| SequenceTable | `qml-components/lib_instrument/SequenceTable.qml` | 是 | 同上；阶段 C3 序列表 |
| MethodSummaryBar | `qml-components/lib_instrument/MethodSummaryBar.qml` | 是 | 同上；阶段 C4 方法总览条 |
| WellPlateView | `qml-components/lib_instrument/WellPlateView.qml` | 是 | 同上；阶段 C5 孔板 |
| FluidSchematic | `qml-components/lib_instrument/FluidSchematic.qml` | 是 | 同上；阶段 C6 流路简图 |
| InstrumentStatusGrid | `qml-components/lib_instrument/InstrumentStatusGrid.qml` | 是 | 同上；阶段 C6 状态表 |
| RunControlBar | `qml-components/lib_instrument/RunControlBar.qml` | 是 | 同上；阶段 C7 运行条 |
| AlarmList | `qml-components/lib_instrument/AlarmList.qml` | 是 | 同上；阶段 C7 报警列表 |
| AlertBar | `qml-components/lib_instrument/AlertBar.qml` | 是 | 同上；阶段 C7 顶栏强提示 |
| AuditLogTable | `qml-components/lib_instrument/AuditLogTable.qml` | 是 | 同上；阶段 C8 审计只读表 |
| VacuumMonitor | `qml-components/lib_instrument/VacuumMonitor.qml` | 是 | 同上 |
| IonSourceStatus | `qml-components/lib_instrument/IonSourceStatus.qml` | 是 | 同上 |
| GradientProgram | `qml-components/lib_instrument/GradientProgram.qml` | 是 | 同上 |
| ThemeManager | `qml-components/lib_filter/ThemeManager.qml` | 是 | 主题；`import` 同 `lib_filter` 或 `QMLExample 1.0` |
| TouchAdapter | `qml-components/lib_filter/TouchAdapter.qml` | 是 | `import QMLExample 1.0` 或相对路径 |
| MainWindow | `demo-app/MainWindow.qml` | 否 | 主界面壳，工程中相对路径引用 |
| NavigationPanel | `demo-app/NavigationPanel.qml` | 否 | 侧栏，相对路径引用 |
| ComponentSearchData | `demo-app/ComponentSearchData.qml` | 否 | 阶段 D2：集中维护组件搜索关键词，供 `ComponentShowcase` 使用 |
| ComponentShowcase | `demo-app/ComponentShowcase.qml` | 否 | 组件展示页本身 |

**说明**

- 各类型**功能上常见缺口**与 **Showcase 演示补充** 的说明见根目录 `COMPONENT_FUNCTIONAL_GAPS.md`（专家清单，非逐文件 API 文档）。
- 阶段 D4：在仓库根目录执行 `pwsh -File scripts\build-smoke.ps1` 可做配置与构建冒烟（需已安装 CMake 与 Qt6，必要时设置 `CMAKE_PREFIX_PATH`）。

- 模块 **URI** 为 `QMLExample`，**版本** 为 `1.0`（见根目录 `CMakeLists.txt`）。发布为 QML 模块时，对库内组件的推荐写法为 `import QMLExample 1.0`，类型名与上表第一列一致。
- `demo-app` 通过 `import "../qml-components/lib_…"` 分目录引用；`ComponentSearchData.qml` 中 `qmlRefById` 与上表路径一致。
