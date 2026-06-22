# 各 QML 组件：功能上仍易见的缺口（专家清单）

> 与 `COMPONENT_INDEX.md` 中可 `import` 的库内类型对照；**现状** 会随版本迭代，以源码为准。  
> 下表为架构/产品维度的**改进方向**，非缺陷列表。

## Core（与输入/展示）

| 组件 | 主要缺口（现状） |
|------|------------------|
| **Card** | 无标题区快捷操作、无与折叠/状态联动的变体。 |
| **NumberBox** | 已支持标度整型 + 小数/后缀；极端**超大范围**仍受 `SpinBox` 整型 `from`/`to` 限制；无显式 `valueModified` 等与编辑结束相关的细分信号。 |
| **IconComponent** | 文本/字族与「真图标资源」未统一；emoji 与 Material 字体易混。 |
| **TextDisplay** | 无多行/富文本、无复制/选中策略。 |
| **Switch / LabeledComboBox** | 枚举与 i18n 未体系化；Combo 虽已有 `activated(int)`，仍无 `textRole`/`ValueRole` 的通用约定。 |
| **GroupBox / Expander** | 内容区无 `default` 直达子项、展开高度与记忆策略。 |
| **ScrollViewer** | 仅容器；无滚动条策略/键盘约定说明。 |
| **Snackbar** | 已支持**同条未消失时再次 `show` 入队**与 `queueLength` / `clearQueue`；无多实例、无跨页全局中心；贴底安全区仍依赖父布局。 |
| **EmptyState** | 多操作、插图资源位弱。 |
| **LoadingOverlay** | 已吞点击；全屏/跨窗口仍依赖放置层级。 |
| **UnitTextField / DateTimeField** | 已有 error 描边+文案；数值语义校验、日期弹出控件、时区仍属业务或另层封装。 |
| **SearchField** | 已有 `committed()`；无防抖/节流 API。 |
| **FormErrorLine / ValidationSummary** | 已有基础形态；与 C++ 校验服务的 `id`/字段名绑定无约定。 |
| **ConnectionStatusBar** | 已有数种 `state`；与权限/互锁/仿真的组合状态未抽象。 |

## Advanced

| 组件 | 主要缺口 |
|------|----------|
| **NavigationView** | 单层列表；无分组/深层路由。 |
| **Pagination** | 页数大时全量页码、无总条数/`pageSize`。 |
| **TableView** | 无列宽/排序/选择/虚拟化；大表性能风险。 |
| **DigitalMeter / ProgressBar** | 已做除零/归一防护；无不确定进度、无动态单位策略。 |
| **DataStatistics** | 四键+写死标签；i18n 不友好。 |
| **Dialog / AppMessageBox** | 危险主按钮/长文滚动/默认焦点策略不统一。 |
| **InfoBar** | 与 `Snackbar`/其它提示的**全局中心**未定义。 |
| **ContextMenu** | 无子菜单/禁用/分隔/超长滚动。 |
| **TabbedStack** | 子项数=标签；无懒加载/可关标签。 |
| **Breadcrumb / PageHeader / AppDrawer** | 面包屑无数据载荷；`Drawer` 无主内容槽约定。 |
| **DescriptionList** | 列宽策略固定。 |
| **SimpleTreeView** | 已 `leafClicked`，仍**仅两层**、无懒加载。 |
| **Badge** | 无 99+、点状等模式。 |
| **ThemedInfoTip** | 以悬停为主；键盘/聚焦读屏待加强。 |

## Instrument

| 组件 | 主要缺口 |
|------|----------|
| **RealTimeChart** | 大数据 QML 内数组、`Timer` 重绘等仍要配合 C++ 合帧/降采样。 |
| **MassSpectrumView** | 与峰列表/选峰的强联动 API 可再收束。 |
| **VacuumMonitor / IonSourceStatus** | 单位/限值写死较多，可配置化。 |
| **GradientProgram** | 横轴已随 `timeRangeMax` 归一；**节点拖拽编辑**、与真实梯度表**双向绑定**仍缺。 |
| **Peak / Sequence 表** | 与 `Model`、排序/筛选/复制 等表格能力。 |
| **MethodSummaryBar** | 装饰性渐变条，**非**与梯度数据一一绑定的真预览。 |
| **Well / Fluid / StatusGrid** | 孔位命名、流路**图元可配置**、栅格**列数**等偏展示原型。 |
| **Run / Alarm / Alert / Audit** | 互锁/急停/权限、报警服务 id、审计防篡改展示/导出等**多属业务或 C++**。 |

## Auxiliary

| 组件 | 主要缺口 |
|------|----------|
| **ThemeManager** | 依赖 `applyTheme` 与**具名 property**；密度/高对比/字体级动效可再收束。 |
| **TouchAdapter** | 以鼠标/缩放手势为主；**工业触控**（最小热区、手套）需环境与规范。 |

---

## Showcase 演示上曾缺的点与仓库内处理（参考）

| 方向 | 说明 |
|------|------|
| **校验流** | `ValidationSummary` 与 `UnitTextField.errorText` 同屏**模拟提交/清除**（见 `ComponentShowcase` 预览）。 |
| **连接态全覆盖** | `ConnectionStatusBar` 预览列齐 **disconnected / reconnecting / connected / readonly / simulation**（在 `ComponentShowcase` 中落实）。 |
| **InfoBar 动态** | 用按钮调用 `show(message, type, duration)` 演示**自动消失**（非仅常显）。 |
| **NumberBox 边界** | 卡片说明与 `exampleCode` 注释**整型 from/to 量级**；预览保留整数+小数两例。 |
| **主题** | `ThemeManager` 卡片说明**与主窗口顶栏**深浅联动。 |
| **TouchAdapter** | 说明本机**鼠标与真触控**差异，勿仅以 console 为准。 |
| **FormErrorLine** | 独立行 + 文案说可与 `UnitTextField` 内嵌配合。 |

以上随 `ComponentShowcase.qml` 维护；若与界面不一致，以**源码预览为准**。
