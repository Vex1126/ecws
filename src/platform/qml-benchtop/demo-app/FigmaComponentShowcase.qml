import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../qml-components/lib_input"
import "../qml-components/lib_table"
import "../qml-components/lib_nav"
import "../qml-components/lib_dialog"
import "../qml-components/lib_data"
import "../qml-components/lib_filter"
import "../qml-components/lib_form"
import "../qml-components/lib_instrument"

Item {
    id: root
    property ThemeManager themeManager
    property string searchText: ""
    /// 0 = 全部 8 类（设计 50 项）；1–8 = 仅该类（与 spec[].cat 对应）；完整目录见 DesignCatalog（合计 81）
    property int libCategory: 0
    /// 嵌入 ComponentShowcase 时隐藏长说明，仅保留薄标题
    property bool compact: false
    function updateTheme() { }

    function hasQuery() { return (searchText || "").trim() !== "" }
    function q() { return (searchText || "").trim().toLowerCase() }
    function specVisible(meta) {
        if (libCategory !== 0 && meta.cat !== libCategory) return false
        if (!hasQuery()) return true
        var t = q()
        var s = (meta.en + " " + meta.zh + " " + meta.tag).toLowerCase()
        return s.indexOf(t) >= 0
    }
    function hasAnyVisibleInFilter() {
        for (var i = 0; i < spec.length; i++) {
            if (specVisible(spec[i])) return true
        }
        return false
    }
    function poolAt(i) {
        return [ c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, c13, c14, c15, c16, c17, c18, c19, c20, c21, c22, c23, c24, c25, c26, c27, c28, c29, c30, c31, c32, c33, c34, c35, c36, c37, c38, c39, c40, c41, c42, c43, c44, c45, c46, c47, c48, c49 ][i]
    }

    readonly property var spec: [
        { en: "Button", zh: "按钮", tag: "1", cat: 1 },
        { en: "TextField", zh: "文本输入", tag: "1", cat: 1 },
        { en: "ComboBox", zh: "下拉选择", tag: "1", cat: 1 },
        { en: "CheckBox", zh: "复选框", tag: "1", cat: 1 },
        { en: "RadioButton", zh: "单选", tag: "1", cat: 1 },
        { en: "Slider", zh: "滑块", tag: "1", cat: 1 },
        { en: "SpinBox", zh: "数字", tag: "1", cat: 1 },
        { en: "Switch", zh: "开关", tag: "1", cat: 1 },
        { en: "DatePicker", zh: "日期", tag: "1", cat: 1 },
        { en: "TextArea", zh: "多行", tag: "1", cat: 1 },
        { en: "PathSelector", zh: "路径", tag: "1", cat: 1 },
        { en: "DataTable", zh: "数据表", tag: "2", cat: 2 },
        { en: "TreeView", zh: "树", tag: "2", cat: 2 },
        { en: "ListView", zh: "列表", tag: "2", cat: 2 },
        { en: "Pagination", zh: "分页", tag: "2", cat: 2 },
        { en: "TabBar", zh: "Tab", tag: "3", cat: 3 },
        { en: "CategoryNav", zh: "分类", tag: "3", cat: 3 },
        { en: "MenuBar", zh: "菜单栏", tag: "3", cat: 3 },
        { en: "Toolbar", zh: "工具栏", tag: "3", cat: 3 },
        { en: "SplitPane", zh: "分割", tag: "3", cat: 3 },
        { en: "CollapsiblePanel", zh: "可折叠", tag: "3", cat: 3 },
        { en: "Card", zh: "卡片", tag: "3", cat: 3 },
        { en: "GroupBox", zh: "分组", tag: "3", cat: 3 },
        { en: "Dialog", zh: "对话框", tag: "4", cat: 4 },
        { en: "ConfirmDialog", zh: "确认", tag: "4", cat: 4 },
        { en: "MessageBox", zh: "消息", tag: "4", cat: 4 },
        { en: "Toast", zh: "轻提示", tag: "4", cat: 4 },
        { en: "DropdownMenu", zh: "下拉菜单", tag: "4", cat: 4 },
        { en: "ContextMenu", zh: "右键", tag: "4", cat: 4 },
        { en: "Tooltip", zh: "说明", tag: "4", cat: 4 },
        { en: "StatusBadge", zh: "状态角标", tag: "5", cat: 5 },
        { en: "StatusIndicator", zh: "指示灯", tag: "5", cat: 5 },
        { en: "ProgressBar", zh: "进度", tag: "5", cat: 5 },
        { en: "LoadingSpinner", zh: "加载", tag: "5", cat: 5 },
        { en: "ParameterDisplay", zh: "参数", tag: "5", cat: 5 },
        { en: "InfoBox", zh: "信息", tag: "5", cat: 5 },
        { en: "SearchBar", zh: "搜索", tag: "6", cat: 6 },
        { en: "FilterPanel", zh: "筛选", tag: "6", cat: 6 },
        { en: "DateRangeSelector", zh: "日期范围", tag: "6", cat: 6 },
        { en: "BatchActionBar", zh: "批量", tag: "6", cat: 6 },
        { en: "FormLayout", zh: "表单布局", tag: "7", cat: 7 },
        { en: "FormGroup", zh: "表单组", tag: "7", cat: 7 },
        { en: "PermissionCheckGroup", zh: "权限", tag: "7", cat: 7 },
        { en: "FormButtons", zh: "按钮", tag: "7", cat: 7 },
        { en: "RealtimeChartPanel", zh: "实时", tag: "8", cat: 8 },
        { en: "SpectrumChart", zh: "谱图", tag: "8", cat: 8 },
        { en: "DeviceModuleCard", zh: "设备卡", tag: "8", cat: 8 },
        { en: "ParameterEditor", zh: "参数", tag: "8", cat: 8 },
        { en: "InstrumentStatusPanel", zh: "状态", tag: "8", cat: 8 },
        { en: "DeviceConnectionCard", zh: "连接", tag: "8", cat: 8 }
    ]

    implicitHeight: col.implicitHeight

    Rectangle { anchors.fill: parent; z: -1; color: themeManager ? themeManager.backgroundColor : "#F5F7F9" }

    Column {
        id: col
        width: parent.width
        spacing: 20

        Text {
            visible: !root.compact
            text: qsTr("Figma 设计规范 — 线稿 8 类、设计命名 50 项（下方）；完整组件目录见 lib_filter/DesignCatalog.qml：50 设计 + 31 扩展 = 81。Figma* 为薄封装/映射。")
            wrapMode: Text.WordWrap
            width: parent.width
            color: themeManager ? themeManager.secondaryTextColor : "#6b6b6b"
            font.pixelSize: 13
        }

        Text {
            visible: root.compact
            text: qsTr("设计稿（Figma）— 本类 50 项中的命名与薄预览（扩展项仅见于 DesignCatalog）")
            wrapMode: Text.WordWrap
            width: parent.width
            font.pixelSize: 14
            font.weight: Font.Medium
            color: themeManager ? themeManager.primaryColor : "#206DB1"
        }

        Repeater {
            model: spec.length
            delegate: ColumnLayout {
                id: dcol
                required property int index
                visible: specVisible(root.spec[dcol.index])
                width: col.width
                spacing: 8
                property var meta: root.spec[dcol.index]

                Text {
                    text: "[类 " + meta.tag + "]  " + meta.en + " · " + meta.zh
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: themeManager ? themeManager.textColor : "#1a1a1a"
                    visible: dcol.visible
                }
                Rectangle {
                    visible: dcol.visible
                    Layout.preferredWidth: dcol.width
                    Layout.preferredHeight: 200
                    radius: 8
                    color: themeManager ? themeManager.surfaceColor : "#ffffff"
                    border.width: 1
                    border.color: themeManager ? themeManager.borderColor : "#e0e0e0"
                    clip: true
                    Loader {
                        anchors.fill: parent
                        anchors.margins: 8
                        sourceComponent: root.poolAt(dcol.index)
                    }
                }
            }
        }
    }

    Component { id: c0;  FigmaButton { } }
    Component { id: c1;  FigmaTextField { } }
    Component { id: c2;  FigmaComboBox { } }
    Component { id: c3;  FigmaCheckBox { } }
    Component { id: c4;  FigmaRadioButton { } }
    Component { id: c5;  FigmaSlider { } }
    Component { id: c6;  FigmaSpinBox { } }
    Component { id: c7;  FigmaSwitch { } }
    Component { id: c8;  FigmaDatePicker { } }
    Component { id: c9;  FigmaTextArea { } }
    Component { id: c10; FigmaPathSelector { } }
    Component { id: c11; FigmaDataTable { } }
    Component { id: c12; FigmaTreeView { } }
    Component { id: c13; FigmaListView { } }
    Component { id: c14; FigmaPagination { } }
    Component { id: c15; FigmaTabBar { } }
    Component { id: c16; FigmaCategoryNav { } }
    Component { id: c17; FigmaMenuBar { } }
    Component { id: c18; FigmaToolbar { } }
    Component { id: c19; FigmaSplitPane { } }
    Component { id: c20; FigmaCollapsiblePanel { } }
    Component { id: c21; FigmaCard { } }
    Component { id: c22; FigmaGroupBox { } }
    Component { id: c23; FigmaDialog { } }
    Component { id: c24; FigmaConfirmDialog { } }
    Component { id: c25; FigmaMessageBox { } }
    Component { id: c26; FigmaToast { } }
    Component { id: c27; FigmaDropdownMenu { } }
    Component { id: c28; FigmaContextMenu { } }
    Component { id: c29; FigmaTooltip { } }
    Component { id: c30; FigmaStatusBadge { } }
    Component { id: c31; FigmaStatusIndicator { } }
    Component { id: c32; FigmaProgressBar { } }
    Component { id: c33; FigmaLoadingSpinner { } }
    Component { id: c34; FigmaParameterDisplay { } }
    Component { id: c35; FigmaInfoBox { } }
    Component { id: c36; FigmaSearchBar { } }
    Component { id: c37; FigmaFilterPanel { } }
    Component { id: c38; FigmaDateRangeSelector { } }
    Component { id: c39; FigmaBatchActionBar { } }
    Component { id: c40; FigmaFormLayout { } }
    Component { id: c41; FigmaFormGroup { } }
    Component { id: c42; FigmaPermissionCheckGroup { } }
    Component { id: c43; FigmaFormButtons { } }
    Component { id: c44; FigmaRealtimeChartPanel { } }
    Component { id: c45; FigmaSpectrumChart { } }
    Component { id: c46; FigmaDeviceModuleCard { } }
    Component { id: c47; FigmaParameterEditor { } }
    Component { id: c48; FigmaInstrumentStatusPanel { } }
    Component { id: c49; FigmaDeviceConnectionCard { } }
}
