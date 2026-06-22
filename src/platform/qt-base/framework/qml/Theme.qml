pragma Singleton
import QtQuick
import QmlBenchtop 1.0

QtObject {
    id: theme

    readonly property color primaryColor: "#3498db"
    readonly property color secondaryColor: "#2ecc71"
    readonly property color accentColor: "#e74c3c"
    /// 与质谱仪上位机 v0.1 设计稿背景色 (#F0F2F5) 对齐
    readonly property color backgroundColor: "#F0F2F5"
    readonly property color surfaceColor: "#FFFFFF"
    readonly property color textPrimary: "#333333"
    readonly property color textSecondary: "#666666"
    readonly property color textDisabled: "#999999"

    /// 输入框正文 / 占位（与 Basic 风格默认 palette 区分，避免浅灰字看不清）
    readonly property color inputTextColor: "#1a1a1a"
    readonly property color inputPlaceholderTextColor: "#5c5c5c"
    readonly property color borderColor: "#E0E0E0"
    readonly property color borderColor2: "#C0C0C0"
    readonly property color dividerColor: "#CCCCCC"

    readonly property color successColor: "#2ecc71"
    readonly property color warningColor: "#f39c12"
    readonly property color errorColor: "#e74c3c"
    readonly property color infoColor: "#3498db"

    /// 字号档：数值均为 px（逻辑像素），仅用于 `font.pixelSize`；禁止使用 `font.pointSize`（pt）。
    readonly property int fontSizeH1: 28
    readonly property int fontSizeH2: 20
    readonly property int fontSizeH3: 18
    /// 面板标题、顶栏/侧栏主导航、表单行标签等
    readonly property int fontSizeBody: 13
    /// 表格与列表单元格正文
    readonly property int fontSizeSmall: 12
    /// 徽章、次行说明等（与辅助同档）
    readonly property int fontSizeCaption: 10
    /// 底栏/遥测等次要一行
    readonly property int fontSizeStatus: 10
    /// 辅助说明、占位提示类
    readonly property int fontSizeHint: 10

    /// 导航与底栏高度随字号略收（仍保持可点区域）
    readonly property int topNavBarHeight: 40
    readonly property int secondaryNavBarHeight: 88
    readonly property int statusBarHeight: 32

    /// 系统日志页：统计卡片与条目（与设计稿浅色块一致）
    readonly property color logStatTotalBg: "#F0F0F0"
    readonly property color logStatSuccessBg: "#E8F8EF"
    readonly property color logStatInfoBg: "#E6F4FF"
    readonly property color logStatWarnBg: "#FFFBE6"
    readonly property color logStatErrorBg: "#FFF1F0"
    readonly property color logBadgeCategoryBg: "#F0F0F0"
    readonly property color logBadgeModuleBg: "#EDE7F6"
    readonly property color logEntryBorder: "#E8E8E8"

    readonly property int radiusSmall: 4
    readonly property int radiusMedium: 8
    readonly property int radiusLarge: 12
    readonly property int radiusXLarge: 16

    readonly property int spacingXS: 4
    readonly property int spacingS: 8
    readonly property int spacingM: 12
    readonly property int spacingL: 16
    readonly property int spacingXL: 20
    readonly property int spacingXXL: 24

    /// INESA 质谱主界面主色：采集/处理卡片区
    readonly property color inesaPrimaryBlue: "#206DB1"
    /// 管理组弱化色（灰蓝），与主色区分
    readonly property color inesaManagementBlue: "#5C7A99"
    /// 主页主内容区背景（与 v0.1 设计稿 #E5E9ED 对齐）
    readonly property color inesaHomeContentBg: "#E5E9ED"
    readonly property color inesaPanelSurface: "#FFFFFF"
    /// 功能主卡片悬停时略提亮
    readonly property color inesaCardHover: "#2E7EC4"

    readonly property var shadowSmall: [{ x: 0, y: 1, blur: 2, spread: 0, color: "#1A000000" }]
    readonly property var shadowMedium: [{ x: 0, y: 2, blur: 4, spread: 0, color: "#1A000000" }]
    readonly property var shadowLarge: [{ x: 0, y: 4, blur: 8, spread: 0, color: "#1A000000" }]
}
