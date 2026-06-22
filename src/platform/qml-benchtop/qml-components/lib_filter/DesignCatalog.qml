import QtQml 2.15

// 设计侧 50 项 + 扩展 31 项 = 合计 81 条逻辑组件（设计内 + 平台/域扩展）。
// 分类键与 MainWindow navCategoryKeys、idLibCategory 一致。
QtObject {
    id: root

    // 与 demo-app MainWindow / ms01figma ComponentLibrary 左侧顺序一致
    readonly property var categoryKeys: [
        "lib_input", "lib_table", "lib_nav", "lib_dialog", "lib_data", "lib_filter", "lib_form", "lib_instrument"
    ]

    function _design50() {
        return [
            { key: "Button", zh: "按钮", cat: "lib_input", tier: "design", source: "F", note: "Fluent Button 系；主色接 ThemeManager" },
            { key: "TextField", zh: "文本输入", cat: "lib_input", tier: "design", source: "F/P", note: "通用 FluTextBox；域内 UnitTextField" },
            { key: "ComboBox", zh: "下拉选择", cat: "lib_input", tier: "design", source: "F/P", note: "FluComboBox；带标签用 LabeledComboBox" },
            { key: "CheckBox", zh: "复选框", cat: "lib_input", tier: "design", source: "F", note: "FluCheckBox" },
            { key: "RadioButton", zh: "单选", cat: "lib_input", tier: "design", source: "F", note: "FluRadioButton / FluRadioButtons" },
            { key: "Slider", zh: "滑块", cat: "lib_input", tier: "design", source: "F", note: "FluSlider / FluRangeSlider" },
            { key: "SpinBox", zh: "数字", cat: "lib_input", tier: "design", source: "F/P", note: "FluSpinBox 或 NumberBox" },
            { key: "Switch", zh: "开关", cat: "lib_input", tier: "design", source: "F/P", note: "FluToggleSwitch 或 SwitchComponent" },
            { key: "DatePicker", zh: "日期", cat: "lib_input", tier: "design", source: "F/P", note: "FluDatePicker；时间串用 DateTimeField" },
            { key: "TextArea", zh: "多行", cat: "lib_input", tier: "design", source: "F", note: "FluMultilineTextBox" },
            { key: "PathSelector", zh: "路径", cat: "lib_input", tier: "design", source: "F+P", note: "TextBox+对话框封装" },
            { key: "DataTable", zh: "数据表", cat: "lib_table", tier: "design", source: "F/P", note: "FluTableView / TableView" },
            { key: "TreeView", zh: "树", cat: "lib_table", tier: "design", source: "F/P", note: "FluTreeView / SimpleTreeView" },
            { key: "ListView", zh: "列表", cat: "lib_table", tier: "design", source: "F+P", note: "ListView+FluItemDelegate" },
            { key: "Pagination", zh: "分页", cat: "lib_table", tier: "design", source: "F/P", note: "FluPagination / Pagination" },
            { key: "TabBar", zh: "Tab", cat: "lib_nav", tier: "design", source: "F/P", note: "FluTabView / Pivot；栈式 TabbedStack" },
            { key: "CategoryNav", zh: "分类导航", cat: "lib_nav", tier: "design", source: "F/P", note: "FluNavigationView / NavigationView" },
            { key: "MenuBar", zh: "菜单栏", cat: "lib_nav", tier: "design", source: "F", note: "FluMenuBar" },
            { key: "Toolbar", zh: "工具栏", cat: "lib_nav", tier: "design", source: "F", note: "FluAppBar" },
            { key: "SplitPane", zh: "分割", cat: "lib_nav", tier: "design", source: "F", note: "FluSplitLayout" },
            { key: "CollapsiblePanel", zh: "可折叠", cat: "lib_nav", tier: "design", source: "F/P", note: "FluExpander / Expander" },
            { key: "Card", zh: "卡片", cat: "lib_nav", tier: "design", source: "F/P", note: "FluFrame / Card" },
            { key: "GroupBox", zh: "分组", cat: "lib_nav", tier: "design", source: "F/P", note: "FluGroupBox / GroupBox" },
            { key: "Dialog", zh: "对话框", cat: "lib_dialog", tier: "design", source: "F/P", note: "FluContentDialog / Dialog" },
            { key: "ConfirmDialog", zh: "确认", cat: "lib_dialog", tier: "design", source: "F/P", note: "ContentDialog 模板 / AppMessageBox" },
            { key: "MessageBox", zh: "消息", cat: "lib_dialog", tier: "design", source: "F/P", note: "同确认流" },
            { key: "Toast", zh: "轻提示", cat: "lib_dialog", tier: "design", source: "F/P", note: "FluInfoBar；底条 Snackbar" },
            { key: "DropdownMenu", zh: "下拉菜单", cat: "lib_dialog", tier: "design", source: "F/P", note: "FluMenu / DropDownButton" },
            { key: "ContextMenu", zh: "右键菜单", cat: "lib_dialog", tier: "design", source: "F/P", note: "FluMenu / ContextMenu" },
            { key: "Tooltip", zh: "说明", cat: "lib_dialog", tier: "design", source: "F/P", note: "FluTooltip / ThemedInfoTip" },
            { key: "StatusBadge", zh: "状态角标", cat: "lib_data", tier: "design", source: "F/P", note: "FluBadge / Badge" },
            { key: "StatusIndicator", zh: "指示灯", cat: "lib_data", tier: "design", source: "F+P", note: "色点；数值用 DigitalMeter" },
            { key: "ProgressBar", zh: "进度", cat: "lib_data", tier: "design", source: "F/P", note: "FluProgressBar / ProgressBar" },
            { key: "LoadingSpinner", zh: "加载", cat: "lib_data", tier: "design", source: "F/P", note: "FluProgressRing / LoadingOverlay" },
            { key: "ParameterDisplay", zh: "参数", cat: "lib_data", tier: "design", source: "P", note: "TextDisplay / DigitalMeter" },
            { key: "InfoBox", zh: "信息", cat: "lib_data", tier: "design", source: "F", note: "InfoBar / BubbleBox / Frame" },
            { key: "SearchBar", zh: "搜索", cat: "lib_filter", tier: "design", source: "F/P", note: "FluAutoSuggestBox / SearchField" },
            { key: "FilterPanel", zh: "筛选", cat: "lib_filter", tier: "design", source: "F+P", note: "Frame+控件组合封装" },
            { key: "DateRangeSelector", zh: "日期范围", cat: "lib_filter", tier: "design", source: "F+P", note: "双日期或日历范围" },
            { key: "BatchActionBar", zh: "批量", cat: "lib_filter", tier: "design", source: "F", note: "FluAppBar+按钮" },
            { key: "FormLayout", zh: "表单布局", cat: "lib_form", tier: "design", source: "F+P", note: "栅格+Fluent 输入" },
            { key: "FormGroup", zh: "表单组", cat: "lib_form", tier: "design", source: "F/P", note: "GroupBox / Expander" },
            { key: "PermissionCheckGroup", zh: "权限", cat: "lib_form", tier: "design", source: "F+P", note: "CheckBox+权限 model" },
            { key: "FormButtons", zh: "表单按钮", cat: "lib_form", tier: "design", source: "F", note: "底栏 FluButton 行" },
            { key: "RealtimeChartPanel", zh: "实时", cat: "lib_instrument", tier: "design", source: "域", note: "RealTimeChart 为主" },
            { key: "SpectrumChart", zh: "谱图", cat: "lib_instrument", tier: "design", source: "域", note: "MassSpectrumView" },
            { key: "DeviceModuleCard", zh: "设备卡", cat: "lib_instrument", tier: "design", source: "F+P", note: "FluFrame+域内容" },
            { key: "ParameterEditor", zh: "参数", cat: "lib_instrument", tier: "design", source: "F+P", note: "Fluent 输入+项目校验" },
            { key: "InstrumentStatusPanel", zh: "状态", cat: "lib_instrument", tier: "design", source: "域", note: "InstrumentStatusGrid 等" },
            { key: "DeviceConnectionCard", zh: "连接", cat: "lib_instrument", tier: "design", source: "P+F", note: "ConnectionStatusBar+壳" }
        ]
    }

    function _extended() {
        return [
            { key: "ColorPicker", zh: "颜色选择", cat: "lib_input", tier: "extended", source: "F", note: "FluColorPicker" },
            { key: "ShortcutPicker", zh: "快捷键", cat: "lib_input", tier: "extended", source: "F", note: "FluShortcutPicker" },
            { key: "LoadingButton", zh: "加载按钮", cat: "lib_input", tier: "extended", source: "F", note: "FluLoadingButton" },
            { key: "ProgressButton", zh: "进度按钮", cat: "lib_input", tier: "extended", source: "F", note: "FluProgressButton" },
            { key: "IconComponent", zh: "图标", cat: "lib_input", tier: "extended", source: "P", note: "项目 IconComponent" },
            { key: "Window", zh: "窗口壳", cat: "lib_nav", tier: "extended", source: "F", note: "FluWindow" },
            { key: "Page", zh: "页面壳", cat: "lib_nav", tier: "extended", source: "F", note: "FluPage / ScrollablePage / ContentPage" },
            { key: "Acrylic", zh: "亚克力", cat: "lib_nav", tier: "extended", source: "F", note: "FluAcrylic" },
            { key: "BreadcrumbBar", zh: "面包屑", cat: "lib_nav", tier: "extended", source: "F/P", note: "FluBreadcrumbBar / BreadcrumbBar" },
            { key: "Router", zh: "路由", cat: "lib_nav", tier: "extended", source: "F", note: "FluRouter" },
            { key: "Tour", zh: "引导", cat: "lib_dialog", tier: "extended", source: "F", note: "FluTour" },
            { key: "CopyableText", zh: "可复制文本", cat: "lib_data", tier: "extended", source: "F", note: "FluCopyableText" },
            { key: "Timeline", zh: "时间线", cat: "lib_data", tier: "extended", source: "F", note: "FluTimeline" },
            { key: "Chart", zh: "通用图", cat: "lib_data", tier: "extended", source: "F", note: "FluChart（非质谱专图）" },
            { key: "QRCode", zh: "二维码", cat: "lib_data", tier: "extended", source: "F", note: "FluQRCode" },
            { key: "ThemeBridge", zh: "主题桥", cat: "lib_filter", tier: "extended", source: "桥", note: "FluentThemeBridge；ThemeManager.pushPaletteToExternal(FluTheme)" },
            { key: "ThemeManager", zh: "主题", cat: "lib_filter", tier: "extended", source: "P", note: "INESA 色板与 applyTheme" },
            { key: "TouchAdapter", zh: "触控", cat: "lib_filter", tier: "extended", source: "P", note: "TouchAdapter" },
            { key: "Pinyin", zh: "拼音检索", cat: "lib_filter", tier: "extended", source: "F", note: "FluPinyin" },
            { key: "VacuumMonitor", zh: "真空", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "IonSourceStatus", zh: "离子源", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "GradientProgram", zh: "梯度程序", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "PeakTable", zh: "峰表", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "SequenceTable", zh: "序列表", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "WellPlateView", zh: "孔板", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "FluidSchematic", zh: "流路", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "RunControlBar", zh: "运行控制", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "MethodSummaryBar", zh: "方法总览", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "AlarmList", zh: "报警列表", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "AlertBar", zh: "顶栏报警", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" },
            { key: "AuditLogTable", zh: "审计表", cat: "lib_instrument", tier: "extended", source: "P", note: "域组件" }
        ]
    }

    readonly property var entries: _design50().concat(_extended())

    function entriesForCategory(cat) {
        var out = []
        var list = root.entries
        for (var i = 0; i < list.length; i++) {
            if (list[i].cat === cat)
                out.push(list[i])
        }
        return out
    }

    function countForCategory(cat) {
        return entriesForCategory(cat).length
    }

    function countTier(tierName) {
        var n = 0
        var list = root.entries
        for (var i = 0; i < list.length; i++) {
            if (list[i].tier === tierName)
                n++
        }
        return n
    }

    readonly property int designCount: countTier("design")
    readonly property int extendedCount: countTier("extended")
    /// 与 entries.length 一致：50 design + 31 extended = 81
    readonly property int totalCount: entries.length
}
