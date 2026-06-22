import QtQuick 2.15
import QtQuick.Controls 2.15

/*
  ThemeManager：位于 qml-components/lib_filter，集中维护 darkMode 与色板，并与
  Figma Make「上位机 v0.1 界面设计」、COMPONENT_LIBRARY.md（主色 #206DB1 等）一致。

  并通过 applyTheme 将可识别属性推入业务组件根节点。
  pushPaletteToExternal(target) 可向 FluentUI FluTheme 等外部对象同步 primaryColor / dark（与 FluentThemeBridge 配合）。

  为让新组件在「组件展示」中随深浅色切换，请同时做到：
  1) 在需要随主题变的维度上，用「具名可写 property」暴露颜色（与下表同名的属性才会被 applyTheme 写入）；
  2) 在 ComponentShowcase 中，Loader.onLoaded 与 Connections.onDarkModeChanged 里对预览根节点调用
     themeManager.applyTheme(根)，与现有卡片一致。

  applyTheme 仅对 component.hasOwnProperty(属性名) 为真的项赋值；未声明的属性会被跳过。
  下列属性会映射到根上的 ThemeManager 色值（方括号内为源）：
  - surfaceColor [surfaceColor]    textColor [textColor]    secondaryTextColor
  - borderColor   titleColor（→textColor）  labelColor（→secondaryTextColor）  iconColor
  - lineColor（→primaryColor）   flowColor   compositionColor（→secondaryColor）  gridColor
  - 若同时有 itemColor 与 backgroundColor：背景→backgroundColor(s页面底)，itemColor→surfaceColor；
    否则仅有 backgroundColor 时 → surfaceColor
  - selectedColor  valueColor（→primary）  unitColor  trackColor
  - activeColor（→primary）  inactiveColor  labelTextColor
  - fieldBackground / fieldBorderColor / stepperBackground / stepperSymbolColor
  - buttonColor / disabledButtonColor / headerColor / rowColor / alternateRowColor
  - standardTextColor / mutedTextColor / staticLabelColor
  补充（阶段 B 常见）：accentColor、actionColor、separatorColor、surface（小浮层底）、
  overlayColor（遮罩）、neutralColor / textOnBadge（角标类）
  - FormErrorLine：errorColor
  - ValidationSummary：surfaceColor、borderColor、textColor、errorColor、titleColor
  - ConnectionStatusBar：surfaceColor、borderColor、textColor、secondaryTextColor、accentColor、errorColor、warnColor、successColor
*/

Item {
    id: root
    
    property bool darkMode: true
    // 主色 / 次强调：与 Figma 组件库 --primary、--primary-hover 一致
    property color primaryColor: "#206DB1"
    property color secondaryColor: darkMode ? "#2A7BC4" : "#1a5a8f"
    // 深色：--bg-dark / --bg-card / --border；浅色：线稿《QML 组件库》企业风（#F5F7F9 页、#FFF 卡、#DCDFE6 边）
    property color backgroundColor: darkMode ? "#1a1a1a" : "#F5F7F9"
    property color surfaceColor: darkMode ? "#2a2a2a" : "#FFFFFF"
    property color textColor: darkMode ? "#ffffff" : "#303133"
    property color secondaryTextColor: darkMode ? "#d1d5db" : "#606266"
    property color borderColor: darkMode ? "#3a3a3a" : "#DCDFE6"
    // 左侧分类栏底（略深于页面 #F5F7F9，便于与主区区分）
    property color navSidebarBackground: darkMode ? "#1a1a1a" : "#F0F2F5"
    // 文档区正文（略浅于主标题，对齐线稿）
    property color docBodyColor: darkMode ? "#e5e7eb" : "#303133"
    // 只读代码块 / 预览槽
    property color codeBlockBackground: darkMode ? "#1e1e1e" : "#F0F2F5"
    property color codeBlockText: darkMode ? "#ffffff" : "#303133"
    property color previewSlotBackground: darkMode ? "#222222" : "#F5F7F9"
    // 线稿中分隔符与圆角
    property color docMutedLineColor: darkMode ? "#6b7280" : "#C0C4CC"
    property int docCardRadius: 4
    property color successColor: "#28A745"
    property color warningColor: "#FFC107"
    property color errorColor: "#DC3545"
    
    // 主题切换方法
    function toggleTheme() {
        root.darkMode = !root.darkMode
    }
    
    // 可识别则写入；新组件见文件头注释中的属性名约定。
    function applyTheme(component) {
        if (!component) return
        if (component.hasOwnProperty("surfaceColor"))
            component.surfaceColor = root.surfaceColor
        if (component.hasOwnProperty("textColor"))
            component.textColor = root.textColor
        if (component.hasOwnProperty("secondaryTextColor"))
            component.secondaryTextColor = root.secondaryTextColor
        if (component.hasOwnProperty("borderColor"))
            component.borderColor = root.borderColor
        if (component.hasOwnProperty("titleColor"))
            component.titleColor = root.textColor
        if (component.hasOwnProperty("labelColor"))
            component.labelColor = root.secondaryTextColor
        if (component.hasOwnProperty("iconColor"))
            component.iconColor = root.textColor
        if (component.hasOwnProperty("lineColor"))
            component.lineColor = root.primaryColor
        if (component.hasOwnProperty("lineColor2"))
            component.lineColor2 = root.secondaryColor
        if (component.hasOwnProperty("flowColor"))
            component.flowColor = root.primaryColor
        if (component.hasOwnProperty("compositionColor"))
            component.compositionColor = root.secondaryColor
        if (component.hasOwnProperty("gridColor"))
            component.gridColor = root.borderColor
        if (component.hasOwnProperty("itemColor") && component.hasOwnProperty("backgroundColor")) {
            // 侧栏式：底用页面色，条目用表面色
            component.backgroundColor = root.backgroundColor
            component.itemColor = root.surfaceColor
        } else if (component.hasOwnProperty("backgroundColor")) {
            component.backgroundColor = root.surfaceColor
        }
        if (component.hasOwnProperty("selectedColor"))
            component.selectedColor = root.primaryColor
        if (component.hasOwnProperty("valueColor"))
            component.valueColor = root.primaryColor
        if (component.hasOwnProperty("unitColor"))
            component.unitColor = root.secondaryTextColor
        if (component.hasOwnProperty("trackColor"))
            component.trackColor = root.borderColor
        if (component.hasOwnProperty("activeColor"))
            component.activeColor = root.primaryColor
        if (component.hasOwnProperty("inactiveColor"))
            component.inactiveColor = root.borderColor
        if (component.hasOwnProperty("labelTextColor"))
            component.labelTextColor = root.textColor
        if (component.hasOwnProperty("fieldBackground"))
            component.fieldBackground = root.darkMode ? "#2a2a2a" : "#ffffff"
        if (component.hasOwnProperty("fieldBorderColor"))
            component.fieldBorderColor = root.borderColor
        if (component.hasOwnProperty("stepperBackground"))
            component.stepperBackground = root.darkMode ? "#4a4a4a" : "#cbd5e1"
        if (component.hasOwnProperty("stepperSymbolColor"))
            component.stepperSymbolColor = root.textColor
        if (component.hasOwnProperty("buttonColor"))
            component.buttonColor = root.darkMode ? "#3a3a3a" : "#e2e8f0"
        if (component.hasOwnProperty("disabledButtonColor"))
            component.disabledButtonColor = root.darkMode ? "#404040" : "#cbd5e1"
        if (component.hasOwnProperty("headerColor"))
            component.headerColor = root.darkMode ? "#3a3a3a" : "#e2e8f0"
        if (component.hasOwnProperty("rowColor"))
            component.rowColor = root.darkMode ? "#3a3a3a" : "#f1f5f9"
        if (component.hasOwnProperty("alternateRowColor"))
            component.alternateRowColor = root.darkMode ? "#404040" : "#e8edf4"
        if (component.hasOwnProperty("standardTextColor"))
            component.standardTextColor = root.textColor
        if (component.hasOwnProperty("mutedTextColor"))
            component.mutedTextColor = root.secondaryTextColor
        if (component.hasOwnProperty("staticLabelColor"))
            component.staticLabelColor = root.textColor
        if (component.hasOwnProperty("accentColor"))
            component.accentColor = root.primaryColor
        if (component.hasOwnProperty("actionColor"))
            component.actionColor = root.primaryColor
        if (component.hasOwnProperty("separatorColor"))
            component.separatorColor = root.borderColor
        if (component.hasOwnProperty("surface"))
            component.surface = root.surfaceColor
        if (component.hasOwnProperty("overlayColor")) {
            var a = root.darkMode ? 0.45 : 0.35
            component.overlayColor = Qt.rgba(0, 0, 0, a)
        }
        if (component.hasOwnProperty("neutralColor"))
            component.neutralColor = root.borderColor
        if (component.hasOwnProperty("textOnBadge"))
            component.textOnBadge = root.darkMode ? "#1a1a1a" : "#0f172a"
        if (component.hasOwnProperty("primaryColor"))
            component.primaryColor = root.primaryColor
        if (component.hasOwnProperty("successColor"))
            component.successColor = root.successColor
        if (component.hasOwnProperty("warningColor"))
            component.warningColor = root.warningColor
        if (component.hasOwnProperty("warnColor"))
            component.warnColor = root.warningColor
        if (component.hasOwnProperty("errorColor"))
            component.errorColor = root.errorColor
        if (component.hasOwnProperty("subtitleColor"))
            component.subtitleColor = root.secondaryTextColor
        if (component.hasOwnProperty("tabBackground"))
            component.tabBackground = root.backgroundColor
        if (component.hasOwnProperty("inactiveColor"))
            component.inactiveColor = root.secondaryTextColor
        if (component.hasOwnProperty("clearButtonColor"))
            component.clearButtonColor = root.secondaryTextColor
        if (component.hasOwnProperty("textOnSurface"))
            component.textOnSurface = root.textColor
        if (component.hasOwnProperty("tipFrameColor"))
            component.tipFrameColor = root.borderColor
        if (component.hasOwnProperty("detailColor"))
            component.detailColor = root.textColor
    }
    
    // 获取主题样式
    function getThemeStyles() {
        return {
            darkMode: root.darkMode,
            primaryColor: root.primaryColor,
            secondaryColor: root.secondaryColor,
            backgroundColor: root.backgroundColor,
            surfaceColor: root.surfaceColor,
            textColor: root.textColor,
            secondaryTextColor: root.secondaryTextColor,
            borderColor: root.borderColor,
            successColor: root.successColor,
            warningColor: root.warningColor,
            errorColor: root.errorColor
        }
    }

    // 将 INESA 色板推送到外部主题对象（如 FluentUI 的 FluTheme），仅当目标存在对应可写属性时赋值。
    function pushPaletteToExternal(target) {
        if (!target)
            return
        if (target.hasOwnProperty("primaryColor"))
            target.primaryColor = root.primaryColor
        if (target.hasOwnProperty("dark"))
            target.dark = root.darkMode
    }
}