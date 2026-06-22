import QtQml 2.15

// 与 ComponentShowcase 中 Loader 一一对应。
// 设计命名与分级条目以 qml-components/lib_filter/DesignCatalog.qml 为目录（50 design + 31 extended = 81）。
// 浅色文档区色板见 ThemeManager。
QtObject {
    id: root

    // 文档化模块引用行（等宽、与 Figma/组件库 @ 引用形式一致；项目为自定义组件路径）
    readonly property var qmlRefById: ({
        "card": "@qml qml-components/lib_input/Card 1.0",
        "numberbox": "@qml qml-components/lib_input/NumberBox 1.0",
        "iconcomponent": "@qml qml-components/lib_input/IconComponent 1.0",
        "textdisplay": "@qml qml-components/lib_input/TextDisplay 1.0",
        "switchcomponent": "@qml qml-components/lib_input/SwitchComponent 1.0",
        "labeledComboBox": "@qml qml-components/lib_input/LabeledComboBox 1.0",
        "groupbox": "@qml qml-components/lib_input/GroupBox 1.0",
        "expander": "@qml qml-components/lib_input/Expander 1.0",
        "scrollviewer": "@qml qml-components/lib_input/ScrollViewer 1.0",
        "snackbar": "@qml qml-components/lib_input/Snackbar 1.0",
        "unittextfield": "@qml qml-components/lib_form/UnitTextField 1.0",
        "searchfield": "@qml qml-components/lib_input/SearchField 1.0",
        "datetimefield": "@qml qml-components/lib_form/DateTimeField 1.0",
        "formerrorline": "@qml qml-components/lib_form/FormErrorLine 1.0",
        "validationsummary": "@qml qml-components/lib_form/ValidationSummary 1.0",
        "emptystate": "@qml qml-components/lib_dialog/EmptyState 1.0",
        "loadingoverlay": "@qml qml-components/lib_nav/LoadingOverlay 1.0",
        "tableview": "@qml qml-components/lib_table/TableView 1.0",
        "pagination": "@qml qml-components/lib_table/Pagination 1.0",
        "simpletreeview": "@qml qml-components/lib_table/SimpleTreeView 1.0",
        "descriptionlist": "@qml qml-components/lib_table/DescriptionList 1.0",
        "connectionstatusbar": "@qml qml-components/lib_nav/ConnectionStatusBar 1.0",
        "navigationview": "@qml qml-components/lib_nav/NavigationView 1.0",
        "breadcrumb": "@qml qml-components/lib_nav/BreadcrumbBar 1.0",
        "pageheader": "@qml qml-components/lib_nav/PageHeader 1.0",
        "appdrawer": "@qml qml-components/lib_nav/AppDrawer 1.0",
        "tabbedstack": "@qml qml-components/lib_nav/TabbedStack 1.0",
        "badge": "@qml qml-components/lib_nav/Badge 1.0",
        "dialog": "@qml qml-components/lib_dialog/Dialog 1.0",
        "infobar": "@qml qml-components/lib_dialog/InfoBar 1.0",
        "progressbar": "@qml qml-components/lib_dialog/ProgressBar 1.0",
        "contextmenu": "@qml qml-components/lib_dialog/ContextMenu 1.0",
        "appmessagebox": "@qml qml-components/lib_dialog/AppMessageBox 1.0",
        "themedinfotip": "@qml qml-components/lib_dialog/ThemedInfoTip 1.0",
        "digitalmeter": "@qml qml-components/lib_data/DigitalMeter 1.0",
        "datastatistics": "@qml qml-components/lib_data/DataStatistics 1.0",
        "thememanager": "@qml qml-components/lib_filter/ThemeManager 1.0",
        "touchadapter": "@qml qml-components/lib_filter/TouchAdapter 1.0",
        "realtimechart": "@qml qml-components/lib_instrument/RealTimeChart 1.0",
        "massspectrumview": "@qml qml-components/lib_instrument/MassSpectrumView 1.0",
        "peaktable": "@qml qml-components/lib_instrument/PeakTable 1.0",
        "sequencetable": "@qml qml-components/lib_instrument/SequenceTable 1.0",
        "methodsummarybar": "@qml qml-components/lib_instrument/MethodSummaryBar 1.0",
        "wellplateview": "@qml qml-components/lib_instrument/WellPlateView 1.0",
        "fluidschematic": "@qml qml-components/lib_instrument/FluidSchematic 1.0",
        "instrumentstatusgrid": "@qml qml-components/lib_instrument/InstrumentStatusGrid 1.0",
        "runcontrolbar": "@qml qml-components/lib_instrument/RunControlBar 1.0",
        "alarmlist": "@qml qml-components/lib_instrument/AlarmList 1.0",
        "alertbar": "@qml qml-components/lib_instrument/AlertBar 1.0",
        "auditlogtable": "@qml qml-components/lib_instrument/AuditLogTable 1.0",
        "vacuummonitor": "@qml qml-components/lib_instrument/VacuumMonitor 1.0",
        "ionsourcestatus": "@qml qml-components/lib_instrument/IonSourceStatus 1.0",
        "gradientprogram": "@qml qml-components/lib_instrument/GradientProgram 1.0"
    })

    readonly property var byId: ({
        "card": "card 卡片 容器 基础 统一样式",
        "numberbox": "numberbox 数字 输入 数值 范围 统一样式",
        "iconcomponent": "iconcomponent 图标 显示 统一样式",
        "textdisplay": "textdisplay 文本 显示 数值 统一样式",
        "switchcomponent": "switchcomponent 开关 控制 统一样式",
        "labeledComboBox": "combobox labeledcombobox 下拉 选择 列表 统一样式",
        "groupbox": "groupbox 分组 框 标题 统一样式",
        "expander": "expander 展开 折叠 统一样式",
        "scrollviewer": "scrollviewer 滚动 区域 统一样式",
        "snackbar": "snackbar 反馈 轻量 底部 统一样式 队列 入队 撤消",
        "emptystate": "emptystate 空 状态 无数据 统一样式",
        "loadingoverlay": "loadingoverlay 加载 遮罩 忙碌 统一样式",
        "unittextfield": "unittextfield 单位 后缀 参量 统一样式",
        "searchfield": "searchfield 搜索 清除 统一样式",
        "datetimefield": "datetimefield 日期 时间 序列 统一样式",
        "formerrorline": "formerrorline 校验 错误 字段 提示 统一样式",
        "validationsummary": "validationsummary 校验 摘要 表单 错误 列表 统一样式",
        "connectionstatusbar": "connectionstatusbar 连接 状态 仪器 网络 仿真 只读 统一样式",
        "navigationview": "navigationview 导航 侧边 结构 统一样式",
        "pagination": "pagination 分页 页码 状态 统一样式",
        "tableview": "tableview 表格 数据 行列 统一样式",
        "digitalmeter": "digitalmeter 仪表 温度 状态 统一样式",
        "datastatistics": "datastatistics 数据 统计 方差 统一样式",
        "dialog": "dialog 对话框 模态 遮罩 统一样式",
        "infobar": "infobar 提示 条 消息 统一样式",
        "progressbar": "progressbar 进度 条 百分比 统一样式",
        "contextmenu": "contextmenu 右键 菜单 上下文 统一样式",
        "tabbedstack": "tabbedstack 标签 页 选项 统一样式",
        "breadcrumb": "breadcrumb 面包 导航 路径 统一样式",
        "pageheader": "pageheader 页头 标题 操作 统一样式",
        "appdrawer": "appdrawer 侧栏 抽屉 统一样式",
        "descriptionlist": "descriptionlist 描述 键值 标签 统一样式",
        "simpletreeview": "simpletreeview 树 展开 统一样式",
        "badge": "badge 角标 徽 统一样式",
        "appmessagebox": "appmessagebox 消息 框 统一样式",
        "themedinfotip": "themedinfotip 悬停 提示 统一样式",
        "realtimechart": "realtimechart 实时 曲线 数据 统一样式",
        "massspectrumview": "massspectrumview 质谱 棒图 mz 统一样式",
        "peaktable": "peaktable 峰 积分 表 TIC 统一样式",
        "sequencetable": "sequencetable 序列 进样 瓶位 统一样式",
        "methodsummarybar": "methodsummarybar 方法 总览 梯度 统一样式",
        "wellplateview": "wellplateview 孔板 架位 瓶位 统一样式",
        "fluidschematic": "fluidschematic 流路 阀 泵 柱 统一样式",
        "instrumentstatusgrid": "instrumentstatusgrid 仪表 状态 阵 统一样式",
        "runcontrolbar": "runcontrolbar 运行 开始 停止 统一样式",
        "alarmlist": "alarmlist 报警 列表 确认 统一样式",
        "alertbar": "alertbar 顶栏 严重 报警 统一样式",
        "auditlogtable": "auditlogtable 审计 操作 记录 只读 统一样式",
        "vacuummonitor": "vacuummonitor 真空 监控 报警 统一样式",
        "ionsourcestatus": "ionsourcestatus 离子 源 状态 监控 统一样式",
        "gradientprogram": "gradientprogram 梯度 洗脱 色谱 程序 统一样式",
        "thememanager": "thememanager 主题 深色 浅色 统一样式",
        "touchadapter": "touchadapter 触控 手势 操作 统一样式"
    })

    readonly property var coreIds: [
        "card", "numberbox", "iconcomponent", "textdisplay", "switchcomponent", "labeledComboBox",
        "groupbox", "expander", "scrollviewer", "snackbar", "emptystate", "loadingoverlay",
        "unittextfield", "searchfield", "datetimefield", "formerrorline", "validationsummary"
    ]
    readonly property var advancedIds: [
        "connectionstatusbar", "navigationview", "pagination", "tableview", "digitalmeter", "datastatistics", "dialog",
        "infobar", "progressbar", "contextmenu", "tabbedstack", "breadcrumb", "pageheader",
        "appdrawer", "descriptionlist", "simpletreeview", "badge", "appmessagebox", "themedinfotip"
    ]
    readonly property var instrumentIds: [
        "realtimechart", "massspectrumview", "vacuummonitor", "ionsourcestatus", "gradientprogram",
        "peaktable", "sequencetable", "methodsummarybar", "wellplateview", "fluidschematic",
        "instrumentstatusgrid", "runcontrolbar", "alarmlist", "alertbar", "auditlogtable"
    ]
    readonly property var auxiliaryIds: [ "thememanager", "touchadapter" ]

    // 8 类互斥 + lib_instrument，与 Loader 的 53 个 id 一一对应（无重复键）
    readonly property var idLibCategory: ({
        "card": "lib_input", "numberbox": "lib_input", "iconcomponent": "lib_input", "textdisplay": "lib_input",
        "switchcomponent": "lib_input", "labeledComboBox": "lib_input", "groupbox": "lib_input", "expander": "lib_input",
        "scrollviewer": "lib_input", "searchfield": "lib_input", "snackbar": "lib_input",
        "unittextfield": "lib_form", "datetimefield": "lib_form", "formerrorline": "lib_form", "validationsummary": "lib_form",
        "tableview": "lib_table", "pagination": "lib_table", "simpletreeview": "lib_table", "descriptionlist": "lib_table",
        "navigationview": "lib_nav", "breadcrumb": "lib_nav", "pageheader": "lib_nav", "appdrawer": "lib_nav",
        "tabbedstack": "lib_nav", "connectionstatusbar": "lib_nav", "badge": "lib_nav", "loadingoverlay": "lib_nav",
        "emptystate": "lib_dialog", "dialog": "lib_dialog", "infobar": "lib_dialog", "progressbar": "lib_dialog",
        "contextmenu": "lib_dialog", "appmessagebox": "lib_dialog", "themedinfotip": "lib_dialog",
        "digitalmeter": "lib_data", "datastatistics": "lib_data", "thememanager": "lib_filter", "touchadapter": "lib_filter",
        "realtimechart": "lib_instrument", "massspectrumview": "lib_instrument", "vacuummonitor": "lib_instrument",
        "ionsourcestatus": "lib_instrument", "gradientprogram": "lib_instrument", "peaktable": "lib_instrument",
        "sequencetable": "lib_instrument", "methodsummarybar": "lib_instrument", "wellplateview": "lib_instrument",
        "fluidschematic": "lib_instrument", "instrumentstatusgrid": "lib_instrument", "runcontrolbar": "lib_instrument",
        "alarmlist": "lib_instrument", "alertbar": "lib_instrument", "auditlogtable": "lib_instrument"
    })

    readonly property var allComponentIds: {
        "card": 1, "numberbox": 1, "iconcomponent": 1, "textdisplay": 1, "switchcomponent": 1, "labeledComboBox": 1,
        "groupbox": 1, "expander": 1, "scrollviewer": 1, "snackbar": 1, "emptystate": 1, "loadingoverlay": 1,
        "unittextfield": 1, "searchfield": 1, "datetimefield": 1, "formerrorline": 1, "validationsummary": 1,
        "connectionstatusbar": 1, "navigationview": 1, "pagination": 1, "tableview": 1, "digitalmeter": 1,
        "datastatistics": 1, "dialog": 1, "infobar": 1, "progressbar": 1, "contextmenu": 1, "tabbedstack": 1,
        "breadcrumb": 1, "pageheader": 1, "appdrawer": 1, "descriptionlist": 1, "simpletreeview": 1, "badge": 1,
        "appmessagebox": 1, "themedinfotip": 1, "realtimechart": 1, "massspectrumview": 1, "peaktable": 1, "sequencetable": 1,
        "methodsummarybar": 1, "wellplateview": 1, "fluidschematic": 1, "instrumentstatusgrid": 1, "runcontrolbar": 1,
        "alarmlist": 1, "alertbar": 1, "auditlogtable": 1, "vacuummonitor": 1, "ionsourcestatus": 1, "gradientprogram": 1,
        "thememanager": 1, "touchadapter": 1
    }
    function allIdsAsArray() {
        var a = []
        for (var k in allComponentIds) a.push(k)
        return a
    }
}
