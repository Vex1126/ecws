import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../qml-components/lib_filter"
import "../qml-components/lib_input"
import "../qml-components/lib_form"
import "../qml-components/lib_table"
import "../qml-components/lib_nav"
import "../qml-components/lib_dialog"
import "../qml-components/lib_data"
import "../qml-components/lib_instrument"

Item {
    id: root

    Rectangle {
        anchors.fill: parent
        z: -1
        color: themeManager ? themeManager.backgroundColor : "#F5F7F9"
    }

    // 与 MainWindow 共用，避免顶栏切换与卡片内各用一套 ThemeManager
    property ThemeManager themeManager

    // core | advanced | instrument | auxiliary | all | lib_*
    property string componentType: "core"
    // 与 MainWindow 顶栏搜索联动时隐藏本页内搜索条、使用 searchText
    property bool useHeaderSearch: false
    property string searchText: ""

    ComponentSearchData { id: sdata }
    DesignCatalog { id: designCatalog }

    readonly property var libCategoryZh: ({
        "lib_input": "基础输入控件",
        "lib_table": "数据表格与列表",
        "lib_nav": "导航与布局",
        "lib_dialog": "对话框与弹窗",
        "lib_data": "数据展示组件",
        "lib_filter": "筛选与搜索",
        "lib_form": "表单组件",
        "lib_instrument": "仪器专用组件"
    })

    function catalogTierCountsForCat(catKey) {
        var d = 0
        var e = 0
        var list = designCatalog.entriesForCategory(catKey)
        for (var i = 0; i < list.length; i++) {
            if (list[i].tier === "design")
                d++
            else if (list[i].tier === "extended")
                e++
        }
        return { design: d, extended: e, total: d + e }
    }
    function isLibCategoryPage() {
        return (root.componentType + "").indexOf("lib_") === 0
    }
    readonly property string catalogGlobalLine: "目录口径（DesignCatalog）：设计 "
            + designCatalog.designCount + " · 扩展 " + designCatalog.extendedCount + " · 合计 " + designCatalog.totalCount
    readonly property string catalogCategoryLine: {
        if (!root.isLibCategoryPage())
            return ""
        if (hasSearchQuery())
            return "全局搜索：匹配所有类别中的实装组件与设计稿（Figma*）命名，与左侧当前类无关"
        var c = root.catalogTierCountsForCat(root.componentType)
        var zh = root.libCategoryZh[root.componentType] !== undefined
                ? root.libCategoryZh[root.componentType]
                : root.componentType
        return "当前类「" + zh + "」：设计 " + c.design + " · 扩展 " + c.extended + " · 小计 " + c.total
    }

    // 子项为 Item 时默认 (0,0) 会叠放，必须用 Column 将搜索与滚动区上下排开
    anchors.fill: parent

    // —— 搜索：空=显示全部；非空= keyBlob 包含查询串（不区分大小写，trim）
    function hasSearchQuery() {
        if (useHeaderSearch)
            return (searchText || "").trim() !== ""
        return searchField && searchField.text.trim() !== ""
    }
    function searchQuery() {
        if (useHeaderSearch)
            return (searchText || "").trim().toLowerCase()
        return hasSearchQuery() ? searchField.text.trim().toLowerCase() : ""
    }
    function matchesSearch(keyBlob) {
        if (!hasSearchQuery()) return true
        var t = searchQuery()
        if (t.length === 0) return true
        return keyBlob.toLowerCase().indexOf(t) >= 0
    }
    function categoryMatch(id) {
        // 有搜索词时：全局匹配，不按左侧当前类别过滤
        if (hasSearchQuery())
            return true
        var t = root.componentType
        if (t === "all") return true
        if (t === "core")
            return sdata.coreIds.indexOf(id) >= 0
        if (t === "advanced")
            return sdata.advancedIds.indexOf(id) >= 0
        if (t === "instrument")
            return sdata.instrumentIds.indexOf(id) >= 0
        if (t === "auxiliary")
            return sdata.auxiliaryIds.indexOf(id) >= 0
        if (sdata.idLibCategory && sdata.idLibCategory[id] !== undefined)
            return sdata.idLibCategory[id] === t
        return false
    }
    function itemVisible(id) {
        if (!categoryMatch(id)) return false
        if (!hasSearchQuery()) return true
        var blob = sdata.byId[id]
        if (blob === undefined) return false
        return matchesSearch(blob)
    }
    function setCardQmlRef(item, compId) {
        if (!item || compId === undefined || compId === null || compId === "")
            return
        var m = sdata.qmlRefById[compId]
        item.qmlModuleRef = m !== undefined ? m : ("@qml project · " + compId)
    }
    function sectionHasMatch(keys) {
        if (!hasSearchQuery()) return true
        for (var i = 0; i < keys.length; i++) {
            var b = sdata.byId[keys[i]]
            if (b !== undefined && matchesSearch(b)) return true
        }
        return false
    }
    function sectionCoreHasMatch() { return sectionHasMatch(sdata.coreIds) }
    function sectionAdvancedHasMatch() { return sectionHasMatch(sdata.advancedIds) }
    function sectionInstrumentHasMatch() { return sectionHasMatch(sdata.instrumentIds) }
    function sectionAuxiliaryHasMatch() { return sectionHasMatch(sdata.auxiliaryIds) }
    function anyIdVisibleInPage() {
        var a = sdata.allIdsAsArray()
        for (var i = 0; i < a.length; i++) {
            if (itemVisible(a[i])) return true
        }
        return false
    }
    function sectionCoreHasAnyVisible() {
        for (var i = 0; i < sdata.coreIds.length; i++) {
            if (itemVisible(sdata.coreIds[i])) return true
        }
        return false
    }
    function sectionAdvancedHasAnyVisible() {
        for (var j = 0; j < sdata.advancedIds.length; j++) {
            if (itemVisible(sdata.advancedIds[j])) return true
        }
        return false
    }
    function sectionInstrumentHasAnyVisible() {
        for (var k = 0; k < sdata.instrumentIds.length; k++) {
            if (itemVisible(sdata.instrumentIds[k])) return true
        }
        return false
    }
    function sectionAuxiliaryHasAnyVisible() {
        for (var m = 0; m < sdata.auxiliaryIds.length; m++) {
            if (itemVisible(sdata.auxiliaryIds[m])) return true
        }
        return false
    }
    function figmaLibCat() {
        var t = root.componentType
        if (t === "lib_input") return 1
        if (t === "lib_table") return 2
        if (t === "lib_nav") return 3
        if (t === "lib_dialog") return 4
        if (t === "lib_data") return 5
        if (t === "lib_filter") return 6
        if (t === "lib_form") return 7
        if (t === "lib_instrument") return 8
        return 0
    }
    /// 全局搜索时设计稿区不按当前类过滤（0 = 8 类全部）
    function figmaLibCatForEmbed() {
        if (hasSearchQuery())
            return 0
        return figmaLibCat()
    }
    function embedFigmaSpecs() {
        return (root.componentType + "").indexOf("lib_") === 0
    }

    function currentPageHasAnyMatch() {
        if (!hasSearchQuery()) return true
        if (root.componentType === "core")
            return sectionCoreHasMatch()
        if (root.componentType === "advanced")
            return sectionAdvancedHasMatch()
        if (root.componentType === "instrument")
            return sectionInstrumentHasMatch()
        if (root.componentType === "auxiliary")
            return sectionAuxiliaryHasMatch()
        if (root.componentType === "all" || (root.componentType + "").indexOf("lib_") === 0) {
            if (root.embedFigmaSpecs() && figmaSpecEmbed)
                return anyIdVisibleInPage() || figmaSpecEmbed.hasAnyVisibleInFilter()
            return anyIdVisibleInPage()
        }
        return anyIdVisibleInPage()
    }

    Column {
        id: mainColumn
        anchors.fill: parent
        spacing: 0

        // 搜索框（与 MainWindow 顶栏联用时可隐藏高度）
        Rectangle {
            id: searchBar
            width: parent.width
            height: useHeaderSearch ? 0 : 60
            visible: !useHeaderSearch
            z: 1
            color: themeManager.backgroundColor

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                Text {
                    text: "搜索组件:"
                    font.pixelSize: 14
                    color: themeManager.textColor
                    Layout.alignment: Qt.AlignVCenter
                }

                TextField {
                    id: searchField
                    Layout.preferredWidth: 300
                    Layout.fillWidth: true
                    Layout.maximumWidth: 480
                    height: 36
                    placeholderText: "搜索组件名称或功能…"

                    background: Rectangle {
                        color: themeManager.surfaceColor
                        border.color: themeManager.borderColor
                        border.width: 1
                        radius: 4
                    }

                    color: themeManager.textColor
                    placeholderTextColor: themeManager.secondaryTextColor
                }
            }
        }

        Rectangle {
            id: catalogStrip
            width: parent.width
            height: themeManager ? Math.max(36, catalogStripInner.implicitHeight + 16) : 0
            clip: true
            color: themeManager.surfaceColor
            z: 1
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: themeManager.borderColor
            }
            Column {
                id: catalogStripInner
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 8
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.bottomMargin: 8
                spacing: 4
                Text {
                    width: parent.width
                    text: root.catalogGlobalLine
                    font.pixelSize: 12
                    color: themeManager.secondaryTextColor
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    visible: root.catalogCategoryLine !== ""
                    text: root.catalogCategoryLine
                    font.pixelSize: 12
                    color: themeManager.primaryColor
                    wrapMode: Text.WordWrap
                }
            }
        }

        // 下方列表：用 Flickable 显式绑定 contentHeight，避免 ScrollView+带 padding 的 Column 低估高度、最后一卡被裁切
        Flickable {
            id: listFlick
            width: parent.width
            height: parent.height - (useHeaderSearch ? 0 : searchBar.height) - catalogStrip.height
            contentWidth: width
            // implicitHeight 含子项与 Column 的上下 padding；ceil + 余量 避免子像素/测量滞后裁掉最后一卡底部
            contentHeight: {
                var c = Math.max(componentsColumn.implicitHeight, componentsColumn.height)
                return Math.max(1, Math.ceil(c) + 8)
            }
            clip: true
            interactive: true
            boundsBehavior: Flickable.StopAtBounds
            // 仅纵向滚动由本区域处理；滚轮优先用于纵向，避免与子项横向 Flickable 抢事件
            flickableDirection: Flickable.VerticalFlick
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: componentsColumn
                width: listFlick.width
                // 子项宽度须扣掉左右 padding，否则仍按全宽布局会向右超出可视区
                readonly property real contentWidth: Math.max(0, width - leftPadding - rightPadding)
                spacing: 24
                topPadding: 24
                leftPadding: 24
                rightPadding: 24
                bottomPadding: 24

                Loader {
                    id: componentsLoader
                    width: componentsColumn.contentWidth
                    height: item ? item.implicitHeight : 0
                    asynchronous: false
                    sourceComponent: {
                        switch (root.componentType) {
                        case "all":
                            return allComponentsComponent
                        case "core":
                            return coreComponentsComponent
                        case "advanced":
                            return advancedComponentsComponent
                        case "instrument":
                            return instrumentComponentsComponent
                        case "auxiliary":
                            return auxiliaryComponentsComponent
                        default:
                            if ((root.componentType + "").indexOf("lib_") === 0)
                                return allComponentsComponent
                            return coreComponentsComponent
                        }
                    }
                }

                FigmaComponentShowcase {
                    id: figmaSpecEmbed
                    width: componentsColumn.contentWidth
                    visible: root.embedFigmaSpecs()
                    themeManager: root.themeManager
                    searchText: root.searchText
                    compact: true
                    libCategory: root.figmaLibCatForEmbed()
                }

                Text {
                    width: componentsColumn.contentWidth
                    visible: root.hasSearchQuery() && !root.currentPageHasAnyMatch()
                    text: "未找到匹配的组件，请尝试其他关键词"
                    font.pixelSize: 14
                    color: themeManager.secondaryTextColor
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    // 基础核心组件
    Component {
        id: coreComponentsComponent
        
        Column {
            width: parent.width
            spacing: 24

            // Card组件
            Loader {
                property string compId: "card"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("card")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "Card 卡片容器"
                    item.description = "子内容在 default 第一子中；随 implicit 增高。预览中可点按钮切换标题/行数，观察高随内容变。"
                    item.previewComponent = cardPreview
                    item.exampleCode = "Card {\n    width: 360\n    title: \"标题\"\n    // default 子项一列即可：\n    Text { text: \"内容\" }\n}\n"
                }
            }
            
            // NumberBox组件
            Loader {
                property string compId: "numberbox"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("numberbox")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "NumberBox 数字输入"
                    item.description = "整型/小数：decimals 0=整数；1…8=小数位，内部为标度整型+可编辑。可选 suffix。注意：整型 from/to 约 ±2e9 量级，极大工程值请在业务或 C++ 侧约束，或换专用编辑器。"
                    item.previewComponent = numberBoxPreview
                    item.exampleCode = "// 小数示例\ndecimals: 2\nvalue: 1.25\nstepSize: 0.01\nsuffix: \"V\"\n// 极大范围时留意 SpinBox 整型上界，避免标度后溢出\n"
                }
            }
            
            // IconComponent组件
            Loader {
                property string compId: "iconcomponent"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("iconcomponent")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "IconComponent 图标组件"
                    item.description = "图标显示组件，支持统一样式配置"
                    item.previewComponent = iconComponentPreview
                    item.exampleCode = "IconComponent {\n    width: 48\n    height: 48\n    iconName: \"📊\"\n    iconSize: 32\n    iconColor: \"#ffffff\"\n}"
                }
            }
            
            // TextDisplay组件
            Loader {
                property string compId: "textdisplay"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("textdisplay")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "TextDisplay 文本显示"
                    item.description = "文本和数值显示组件，支持统一样式配置"
                    item.previewComponent = textDisplayPreview
                    item.exampleCode = "TextDisplay {\n    width: 200\n    height: 60\n    label: \"显示文本\"\n    text: \"示例文本内容\"\n    textSize: 16\n    bold: true\n}"
                }
            }
            
            // SwitchComponent组件
            Loader {
                property string compId: "switchcomponent"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("switchcomponent")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "SwitchComponent 开关组件"
                    item.description = "开关控制组件，支持统一样式配置"
                    item.previewComponent = switchComponentPreview
                    item.exampleCode = "SwitchComponent {\n    width: 200\n    height: 40\n    label: \"启用功能\"\n    checked: true\n    activeColor: \"#0078d4\"\n}"
                }
            }

            // LabeledComboBox（原与 Qt ComboBox 同名，文件为 LabeledComboBox.qml）
            Loader {
                property string compId: "labeledComboBox"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("labeledComboBox")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "LabeledComboBox 下拉选择"
                    item.description = "带标签的下拉选择（避免与 QtQuick.Controls.ComboBox 同名）"
                    item.previewComponent = labeledComboBoxPreview
                    item.exampleCode = "LabeledComboBox {\n    width: 200\n    height: 60\n    label: \"选择项\"\n    model: [\"A\", \"B\", \"C\"]\n    currentIndex: 0\n}"
                }
            }

            // GroupBox
            Loader {
                property string compId: "groupbox"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("groupbox")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "GroupBox 分组框"
                    item.description = "带标题栏的内容分组容器"
                    item.previewComponent = groupBoxPreview
                    item.exampleCode = "GroupBox {\n    width: 400\n    height: 200\n    title: \"参数组\"\n    Text { text: \"组内内容\" }\n}"
                }
            }

            // Expander
            Loader {
                property string compId: "expander"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("expander")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "Expander 展开容器"
                    item.description = "可展开/收起的区域，点击标题切换"
                    item.previewComponent = expanderPreview
                    item.exampleCode = "Expander {\n    width: 400\n    height: 200\n    title: \"高级选项\"\n    expanded: true\n    Text { text: \"详细内容\" }\n}"
                }
            }

            // ScrollViewer
            Loader {
                property string compId: "scrollviewer"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("scrollviewer")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ScrollViewer 滚动区域"
                    item.description = "内嵌滚动的内容区，子项由外部填充"
                    item.previewComponent = scrollViewerPreview
                    item.exampleCode = "ScrollViewer {\n    width: 400\n    height: 200\n    // 在内部放置可滚动子项\n}"
                }
            }

            Loader {
                property string compId: "snackbar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("snackbar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "Snackbar 轻提示"
                    item.description = "贴底条；**当前条未结束时再次 show 会入队**（queueLength 为未上屏数）。可 clearQueue。可选撤消与 displayMs。"
                    item.previewComponent = snackbarPreview
                    item.exampleCode = "// 单条\nshow(\"已保存\", \"\", null)\n// 队列入队 3 条\nclearQueue(); show(\"1\"); show(\"2\"); show(\"3\")\n// 带撤消\nshow(\"已删除\", \"撤消\", function() { })\n"
                }
            }

            Loader {
                property string compId: "emptystate"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("emptystate")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "EmptyState 空状态"
                    item.description = "无数据占位与单主操作；多按钮/插图需在业务中叠放子项或扩展壳组件。"
                    item.previewComponent = emptyStatePreview
                    item.exampleCode = "EmptyState {\n    title: \"暂无数据\"\n    actionLabel: \"新建\"\n}\n"
                }
            }

            Loader {
                property string compId: "loadingoverlay"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("loadingoverlay")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "LoadingOverlay 加载遮罩"
                    item.description = "在局部区域上叠半透明遮罩与忙碌指示"
                    item.previewComponent = loadingOverlayPreview
                    item.exampleCode = "LoadingOverlay { anchors.fill: parent; active: true }\n"
                }
            }

            Loader {
                property string compId: "unittextfield"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("unittextfield")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "UnitTextField 带单位输入"
                    item.description = "标签 + 输入框 + 右侧单位，适合 m/z、流速等"
                    item.previewComponent = unitTextFieldPreview
                    item.exampleCode = "UnitTextField {\n    label: \"流速\"\n    unit: \"mL/min\"\n    text: \"1.0\"\n    errorText: \"\"  // 非空时红框+下方说明\n}\n"
                }
            }

            Loader {
                property string compId: "searchfield"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("searchfield")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "SearchField 可清除搜索"
                    item.description = "带一键清除的搜索行"
                    item.previewComponent = searchFieldPreview
                    item.exampleCode = "SearchField {\n    placeholderText: \"搜索...\"\n    onCommitted: { /* 与回车/小键盘回车 */ }\n}\n"
                }
            }

            Loader {
                property string compId: "datetimefield"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("datetimefield")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "DateTimeField 日期时间"
                    item.description = "字符串型日期时间，业务侧可再做格式校验"
                    item.previewComponent = dateTimeFieldPreview
                    item.exampleCode = "DateTimeField { label: \"进样时间\"; text: \"2026-04-24 10:30:00\" }\n"
                }
            }

            Loader {
                property string compId: "formerrorline"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("formerrorline")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "FormErrorLine 字段错误行"
                    item.description = "独立一行或配合 UnitTextField/DateTimeField 的 errorText；与 ValidationSummary 分工：字段级 vs 表单级。"
                    item.previewComponent = formErrorLinePreview
                    item.exampleCode = "FormErrorLine { text: \"超出允许量程\"; errorColor: \"#DC3545\" }\n// 与 C++ 校验服务绑定时建议统一 fieldId 约定\n"
                }
            }

            Loader {
                property string compId: "validationsummary"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("validationsummary")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ValidationSummary 校验摘要"
                    item.description = "表单级 messages；预览中可点「模拟提交」与字段 error 同屏；与 C++ 层建议用相同 requestId/字段 key 回传。"
                    item.previewComponent = validationSummaryPreview
                    item.exampleCode = "ValidationSummary {\n    messages: [ \"流速未填\", \"方法未保存\" ]\n    title: \"请修正以下问题\"\n}\n// 与 UnitTextField.errorText 可并存：摘要 + 旁注\n"
                }
            }
        }
    }
    
    // 进阶功能组件
    Component {
        id: advancedComponentsComponent
        
        Column {
            width: parent.width
            spacing: 24
            
            Loader {
                property string compId: "connectionstatusbar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("connectionstatusbar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ConnectionStatusBar 连接状态"
                    item.description = "state: disconnected|reconnecting|connected|readonly|simulation；预览中五种并列。与互锁/权限组合可在业务层叠多个条或扩 detail。"
                    item.previewComponent = connectionStatusBarPreview
                    item.exampleCode = "ConnectionStatusBar {\n    state: \"readonly\"\n    detail: \"当前用户无写权限\"\n}\n"
                }
            }

            // NavigationView组件
            Loader {
                property string compId: "navigationview"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("navigationview")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "NavigationView 导航组件"
                    item.description = "导航功能组件，支持侧边导航和层级结构"
                    item.previewComponent = navigationViewPreview
                    item.exampleCode = "NavigationView {\n    width: 240\n    height: 300\n    items: [\n        { icon: \"📦\", title: \"基础组件\" },\n        { icon: \"⚡\", title: \"进阶组件\" },\n        { icon: \"🔬\", title: \"仪器组件\" },\n        { icon: \"🔧\", title: \"辅助组件\" }\n    ]\n}"
                }
            }
            
            // Pagination组件
            Loader {
                property string compId: "pagination"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("pagination")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "Pagination 分页组件"
                    item.description = "分页功能组件，支持页码切换和状态显示"
                    item.previewComponent = paginationPreview
                    item.exampleCode = "Pagination {\n    width: 400\n    height: 40\n    pageCount: 5\n    currentPage: 2\n}"
                }
            }
            
            // TableView组件
            Loader {
                property string compId: "tableview"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("tableview")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "TableView 表格组件"
                    item.description = "表格数据显示组件，支持行列管理和样式配置"
                    item.previewComponent = tableViewPreview
                    item.exampleCode = "TableView {\n    width: 600\n    height: 300\n    headers: [\"序号\", \"名称\", \"数值\", \"状态\"]\n    rows: [\n        [\"1\", \"参数1\", \"100\", \"正常\"],\n        [\"2\", \"参数2\", \"200\", \"警告\"],\n        [\"3\", \"参数3\", \"300\", \"正常\"],\n        [\"4\", \"参数4\", \"400\", \"异常\"]\n    ]\n}"
                }
            }
            
            // DigitalMeter组件
            Loader {
                property string compId: "digitalmeter"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("digitalmeter")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "DigitalMeter 仪表组件"
                    item.description = "仪表和状态显示组件，支持数值显示和状态指示"
                    item.previewComponent = digitalMeterPreview
                    item.exampleCode = "DigitalMeter {\n    width: 200\n    height: 120\n    label: \"温度\"\n    value: 75\n    minimum: 0\n    maximum: 100\n    unit: \"°C\"\n    valueColor: \"#28A745\"\n}"
                }
            }

            Loader {
                property string compId: "datastatistics"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("datastatistics")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "DataStatistics 数据统计"
                    item.description = "在卡片中展示多组统计量（和、平均值、方差、R²）"
                    item.previewComponent = dataStatisticsPreview
                    item.exampleCode = "DataStatistics {\n    width: 400\n    height: 300\n    statistics: { total: 100, average: 25, variance: 10, rSquared: 0.99 }\n    title: \"统计\"\n}"
                }
            }

            Loader {
                property string compId: "dialog"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("dialog")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "Dialog 对话框"
                    item.description = "全屏遮罩的模态对话框，含标题、正文与主/次按钮"
                    item.previewComponent = dialogPreview
                    item.exampleCode = "Dialog {\n    anchors.fill: parent\n    title: \"提示\"\n    message: \"内容\"\n    visible: true\n}\n\ndialog.show()\n"
                }
            }

            Loader {
                property string compId: "infobar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("infobar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "InfoBar 信息条"
                    item.description = "顶栏提示；预览中点按钮调用 show() 后自动消失。与 Snackbar 的选用关系由产品统一（本库不强制全局中心）。"
                    item.previewComponent = infoBarPreview
                    item.exampleCode = "infoBar.show(\"已保存\", \"success\", 3000)\n// 参数：message, type, durationMs\n"
                }
            }

            Loader {
                property string compId: "progressbar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("progressbar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ProgressBar 进度条"
                    item.description = "标签 + 条形 + 百分比文字"
                    item.previewComponent = progressBarPreview
                    item.exampleCode = "ProgressBar {\n    width: 400\n    height: 60\n    label: \"进度\"\n    value: 50\n    minimum: 0\n    maximum: 100\n}"
                }
            }

            Loader {
                property string compId: "contextmenu"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("contextmenu")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ContextMenu 上下文菜单"
                    item.description = "在指定位置弹出菜单项与回调（点按钮演示）"
                    item.previewComponent = contextMenuPreview
                    item.exampleCode = "contextMenu.show(x, y, [\n    { text: \"复制\", action: function() { } },\n    { text: \"删除\", action: function() { } }\n])"
                }
            }

            Loader {
                property string compId: "tabbedstack"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("tabbedstack")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "TabbedStack 标签页"
                    item.description = "TabBar + 多页内容，子项数量与 tabLabels 一致"
                    item.previewComponent = tabbedStackPreview
                    item.exampleCode = "TabbedStack {\n    tabLabels: [\"A\", \"B\"]\n    Text { text: \"页1\" }\n    Text { text: \"页2\" }\n}\n"
                }
            }

            Loader {
                property string compId: "breadcrumb"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("breadcrumb")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "BreadcrumbBar 面包屑"
                    item.description = "路径分段，前段可点（末段为当前）"
                    item.previewComponent = breadcrumbBarPreview
                    item.exampleCode = "BreadcrumbBar { segments: [\"仪器\", \"方法\", \"MRM\"] }\n"
                }
            }

            Loader {
                property string compId: "pageheader"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("pageheader")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "PageHeader 页头"
                    item.description = "左标题/副标题，右操作为子项"
                    item.previewComponent = pageHeaderPreview
                    item.exampleCode = "PageHeader {\n    title: \"方法\"\n    Button { text: \"保存\" }\n}\n"
                }
            }

            Loader {
                property string compId: "appdrawer"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("appdrawer")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "AppDrawer 侧拉抽屉"
                    item.description = "左缘 Drawer，子项作为抽屉内导航区"
                    item.previewComponent = appDrawerPreview
                    item.exampleCode = "AppDrawer { Text { text: \"项1\" } }\n// drawer.open() / close()\n"
                }
            }

            Loader {
                property string compId: "descriptionlist"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("descriptionlist")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "DescriptionList 键值表"
                    item.description = "两列描述列表，适合只读参量区"
                    item.previewComponent = descriptionListPreview
                    item.exampleCode = "DescriptionList { rows: [ { label: \"名称\", value: \"x\" } ] }\n"
                }
            }

            Loader {
                property string compId: "simpletreeview"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("simpletreeview")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "SimpleTreeView 简易树"
                    item.description = "两层结构，可折叠（数据为 JS 树）"
                    item.previewComponent = simpleTreeViewPreview
                    item.exampleCode = "SimpleTreeView {\n    tree: [ { title: \"组\", open: true, children: [ { title: \"叶\" } ] } ]\n    onLeafClicked: function (i, j) { /* 组索引、叶索引 */ }\n}\n"
                }
            }

            Loader {
                property string compId: "badge"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("badge")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "Badge 角标"
                    item.description = "状态/计数小标签，多 variant 配色"
                    item.previewComponent = badgePreview
                    item.exampleCode = "Badge { text: \"2\"; variant: \"error\" }\n"
                }
            }

            Loader {
                property string compId: "appmessagebox"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("appmessagebox")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "AppMessageBox 消息框"
                    item.description = "统一样式的确定/确定取消/是否取消（Popup）"
                    item.previewComponent = appMessageBoxPreview
                    item.exampleCode = "appMessageBox.standardButtons = 2; appMessageBox.open()\n"
                }
            }

            Loader {
                property string compId: "themedinfotip"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("themedinfotip")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ThemedInfoTip 悬停说明"
                    item.description = "「?」+ 主题化 ToolTip，用于参量旁注"
                    item.previewComponent = themedInfoTipPreview
                    item.exampleCode = "ThemedInfoTip { tip: \"短说明\" }\n"
                }
            }
        }
    }
    
    // 仪器专属组件
    Component {
        id: instrumentComponentsComponent
        
        Column {
            width: parent.width
            spacing: 24
            
            // RealTimeChart组件
            Loader {
                property string compId: "realtimechart"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("realtimechart")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "RealTimeChart 实时曲线"
                    item.description = "双系列 TIC、游标、缩放与平移；dataPoints 为 {t,y}；timeCursorChanged 可接峰表"
                    item.previewComponent = realTimeChartPreview
                    item.exampleCode = "RealTimeChart {\n    width: 600\n    height: 400\n    title: \"实时数据\"\n    xAxisLabel: \"时间 (s)\"\n    yAxisLabel: \"数值\"\n}\n\naddData(t, y)  // 系列1\nclearData()\n"
                }
            }

            Loader {
                property string compId: "massspectrumview"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("massspectrumview")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "MassSpectrumView 质谱棒图"
                    item.description = "m/z 横轴、相对强度棒图；peaks: {mz, intensity}"
                    item.previewComponent = massSpectrumViewPreview
                    item.exampleCode = "MassSpectrumView { peaks: [ { mz: 150, intensity: 0.8 } ] }\n"
                }
            }
            
            // VacuumMonitor组件
            Loader {
                property string compId: "vacuummonitor"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("vacuummonitor")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "VacuumMonitor 真空度监控"
                    item.description = "真空度监控组件，支持真空度状态显示和报警功能"
                    item.previewComponent = vacuumMonitorPreview
                    item.exampleCode = "VacuumMonitor {\n    width: 300\n    height: 200\n    vacuumValue: 1e-6\n    threshold: 1e-5\n    label: \"真空度\"\n}"
                }
            }
            
            // IonSourceStatus组件
            Loader {
                property string compId: "ionsourcestatus"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("ionsourcestatus")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "IonSourceStatus 离子源状态"
                    item.description = "离子源状态显示组件，支持离子源各种参数的监控和状态指示"
                    item.previewComponent = ionSourceStatusPreview
                    item.exampleCode = "IonSourceStatus {\n    width: 300\n    height: 250\n    ionSourceOn: true\n    temperature: 200\n    voltage: 3500\n    sourceType: \"ESI\"\n}"
                }
            }
            
            // GradientProgram组件
            Loader {
                property string compId: "gradientprogram"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("gradientprogram")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "GradientProgram 梯度程序"
                    item.description = "梯度洗脱程序配置组件，支持梯度曲线的可视化和参数配置"
                    item.previewComponent = gradientProgramPreview
                    item.exampleCode = "GradientProgram {\n    width: 600\n    height: 400\n    title: \"色谱梯度程序\"\n    gradientSteps: [\n        { time: 0, flow: 1.0, composition: 90 },\n        { time: 5, flow: 1.0, composition: 90 },\n        { time: 15, flow: 1.0, composition: 50 },\n        { time: 20, flow: 1.0, composition: 10 },\n        { time: 25, flow: 1.0, composition: 10 },\n        { time: 26, flow: 1.0, composition: 90 },\n        { time: 30, flow: 1.0, composition: 90 }\n    ]\n}"
                }
            }

            Loader {
                property string compId: "peaktable"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("peaktable")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "PeakTable 峰/积分表"
                    item.description = "RT/面积/高度等列，行选与 rowActivated 便于与谱图联动"
                    item.previewComponent = peakTablePreview
                    item.exampleCode = "PeakTable { selectedRow: 0 }\n"
                }
            }
            Loader {
                property string compId: "sequencetable"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("sequencetable")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "SequenceTable 序列表"
                    item.description = "进样行状态、错误列；currentRow 可与孔板联动"
                    item.previewComponent = sequenceTablePreview
                    item.exampleCode = "SequenceTable { currentRow: 0 }\n"
                }
            }
            Loader {
                property string compId: "methodsummarybar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("methodsummarybar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "MethodSummaryBar 方法总览条"
                    item.description = "与 GradientProgram 同色系，关键只读参量 + 小时间条"
                    item.previewComponent = methodSummaryBarPreview
                    item.exampleCode = "MethodSummaryBar { methodName: \"MRM_01\" }\n"
                }
            }
            Loader {
                property string compId: "wellplateview"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("wellplateview")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "WellPlateView 孔板"
                    item.description = "网格状态色 + currentWell 高亮"
                    item.previewComponent = wellPlateViewPreview
                    item.exampleCode = "WellPlateView { currentWell: 0 }\n"
                }
            }
            Loader {
                property string compId: "fluidschematic"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("fluidschematic")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "FluidSchematic 流路简图"
                    item.description = "阀/泵/柱/MS 色块 + ToolTip"
                    item.previewComponent = fluidSchematicPreview
                    item.exampleCode = "FluidSchematic { nodeStates: [1,1,1,1] }\n"
                }
            }
            Loader {
                property string compId: "instrumentstatusgrid"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("instrumentstatusgrid")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "InstrumentStatusGrid 状态表"
                    item.description = "多路数值 + 单位（真空/压/温等）"
                    item.previewComponent = instrumentStatusGridPreview
                    item.exampleCode = "InstrumentStatusGrid { values: [\"1e-6\", \"100\"] }\n"
                }
            }
            Loader {
                property string compId: "runcontrolbar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("runcontrolbar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "RunControlBar 运行控制条"
                    item.description = "状态 + 开始/暂停/停止 + 剩余时间位"
                    item.previewComponent = runControlBarPreview
                    item.exampleCode = "RunControlBar { runStateText: \"运行中\" }\n"
                }
            }
            Loader {
                property string compId: "alarmlist"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("alarmlist")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "AlarmList 活动报警"
                    item.description = "按级别色区分，可确认（业务写回 model）"
                    item.previewComponent = alarmListPreview
                    item.exampleCode = "AlarmList { }\n"
                }
            }
            Loader {
                property string compId: "alertbar"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("alertbar")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "AlertBar 顶栏强提示"
                    item.description = "与 InfoBar 区分：严重级高对比条，含关闭"
                    item.previewComponent = alertBarPreview
                    item.exampleCode = "AlertBar { message: \"...\"; level: \"error\" }\n"
                }
            }
            Loader {
                property string compId: "auditlogtable"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("auditlogtable")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "AuditLogTable 审计/操作表"
                    item.description = "只读四列 + 本地子串过滤"
                    item.previewComponent = auditLogTablePreview
                    item.exampleCode = "AuditLogTable { logRows: [ [\"时间\", \"U\", \"操作\", \"\"] ] }\n"
                }
            }
        }
    }
    
    // 辅助优化组件
    Component {
        id: auxiliaryComponentsComponent
        
        Column {
            width: parent.width
            spacing: 24
            
            // ThemeManager组件
            Loader {
                property string compId: "thememanager"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("thememanager")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "ThemeManager 主题管理"
                    item.description = "深色/浅色与 applyTheme；与主窗口顶栏「浅色/深色」同一套色板时，全窗与展示页同步。新组件需暴露与头文件注释一致的可写颜色 property。"
                    item.previewComponent = themeManagerPreview
                    item.exampleCode = "ThemeManager {\n    id: themeManager\n    darkMode: true\n}\n\n// 切换主题\nthemeManager.toggleTheme()\n\n// 应用主题到组件\nthemeManager.applyTheme(component)"
                }
            }
            
            // TouchAdapter组件
            Loader {
                property string compId: "touchadapter"
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.itemVisible("touchadapter")
                asynchronous: false
                sourceComponent: componentCard
                onLoaded: {
                    root.setCardQmlRef(item, compId)
                    item.title = "TouchAdapter 触控适配"
                    item.description = "本机多鼠标/捏合为演示；产线真机触控请按最小热区（如 9mm）实机验收，勿仅依赖下方 console 日志。"
                    item.previewComponent = touchAdapterPreview
                    item.exampleCode = "TouchAdapter {\n    width: 400\n    height: 300\n    touchEnabled: true\n    touchRadius: 20\n}\n\ntouchAdapter.resetTouch()\ntouchAdapter.setTouchEnabled(true)\n"
                }
            }
        }
    }

    // 全部：顺序加载四类 Component，复用各分类的 Column
    Component {
        id: allComponentsComponent
        Column {
            width: parent.width
            spacing: 32

            Text {
                text: "基础核心组件"
                width: parent.width
                visible: root.sectionCoreHasAnyVisible()
                font.pixelSize: 15
                font.weight: Font.Medium
                color: themeManager.primaryColor
            }
            Loader {
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.sectionCoreHasAnyVisible()
                asynchronous: false
                sourceComponent: coreComponentsComponent
            }
            Text {
                text: "进阶功能组件"
                width: parent.width
                visible: root.sectionAdvancedHasAnyVisible()
                font.pixelSize: 15
                font.weight: Font.Medium
                color: themeManager.primaryColor
            }
            Loader {
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.sectionAdvancedHasAnyVisible()
                asynchronous: false
                sourceComponent: advancedComponentsComponent
            }
            Text {
                text: "仪器专属组件"
                width: parent.width
                visible: root.sectionInstrumentHasAnyVisible()
                font.pixelSize: 15
                font.weight: Font.Medium
                color: themeManager.primaryColor
            }
            Loader {
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.sectionInstrumentHasAnyVisible()
                asynchronous: false
                sourceComponent: instrumentComponentsComponent
            }
            Text {
                text: "辅助优化组件"
                width: parent.width
                visible: root.sectionAuxiliaryHasAnyVisible()
                font.pixelSize: 15
                font.weight: Font.Medium
                color: themeManager.primaryColor
            }
            Loader {
                width: parent.width
                height: (visible && item) ? item.implicitHeight : 0
                visible: root.sectionAuxiliaryHasAnyVisible()
                asynchronous: false
                sourceComponent: auxiliaryComponentsComponent
            }
        }
    }
    
    // 展示卡片：单根 Column 布局，不再经 Card 的 default→contentItem，避免子项 height=0 时标题/说明/预览叠画、预览不显示
    Component {
        id: componentCard

        Item {
            id: card
            // 与视口同宽但限制最大宽度；不用 anchors 居中，避免作为 Loader 子项时 item.height=0 导致多卡重叠
            width: Math.min(560, parent.width)
            x: parent.width > 0 ? (parent.width - width) * 0.5 : 0
            implicitHeight: cardColumn.implicitHeight + 32
            height: implicitHeight
            clip: true

            property string title: ""
            property string description: ""
            property Component previewComponent: null
            property string exampleCode: ""
            property string qmlModuleRef: ""
            // 0=代码 1=属性（与文档区切换，线稿在卡片右上）
            property int docView: 0

            Rectangle {
                anchors.fill: parent
                color: themeManager.surfaceColor
                border.color: themeManager.borderColor
                border.width: 1
                radius: themeManager.docCardRadius
            }

            Column {
                id: cardColumn
                x: 16
                y: 16
                width: Math.max(0, parent.width - 32)
                spacing: 12

                RowLayout {
                    width: parent.width
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            visible: card.title !== ""
                            text: card.title
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            color: themeManager.textColor
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: card.qmlModuleRef !== ""
                            text: card.qmlModuleRef
                            font.pixelSize: 12
                            font.family: "Consolas, 'Courier New', monospace"
                            color: themeManager.secondaryTextColor
                            wrapMode: Text.WrapAnywhere
                        }
                    }
                    Row {
                        Layout.alignment: Qt.AlignTop
                        spacing: 2
                        Text {
                            text: "代码"
                            font.pixelSize: 13
                            font.weight: card.docView === 0 ? Font.DemiBold : Font.Normal
                            color: card.docView === 0 ? themeManager.primaryColor : themeManager.secondaryTextColor
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.docView = 0 }
                        }
                        Text { text: " | "; color: themeManager.docMutedLineColor; font.pixelSize: 12 }
                        Text {
                            text: "属性"
                            font.pixelSize: 13
                            font.weight: card.docView === 1 ? Font.DemiBold : Font.Normal
                            color: card.docView === 1 ? themeManager.primaryColor : themeManager.secondaryTextColor
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.docView = 1 }
                        }
                    }
                }
                Text {
                    text: card.description
                    width: parent.width
                    font.pixelSize: 14
                    color: themeManager.docBodyColor
                    wrapMode: Text.WordWrap
                }
                Text {
                    text: "可视化示例"
                    width: parent.width
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: themeManager.secondaryTextColor
                }
                Flickable {
                    id: previewFlick
                    width: parent.width
                    height: 300
                    clip: true
                    contentY: 0
                    contentHeight: height
                    // 与卡片 surface 区分的槽位背景，随主题变化
                    Rectangle {
                        z: -1
                        anchors.fill: parent
                        color: themeManager.previewSlotBackground
                    }
                    // 不撑破外层 Column：比视口宽时可在预览槽内横滑；窄控件则拉满槽宽便于点选、输入
                    contentWidth: {
                        if (!previewContentLoader.item)
                            return width
                        var it = previewContentLoader.item
                        return Math.max(width, Math.max(it.width, it.implicitWidth))
                    }
                    interactive: contentWidth > width
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: previewContentLoader
                        z: 1
                        x: 0
                        y: 0
                        height: 300
                        asynchronous: false
                        sourceComponent: card.previewComponent
                        onLoaded: {
                            if (item) {
                                var nat = Math.max(item.width, item.implicitWidth)
                                if (nat < previewFlick.width)
                                    item.width = previewFlick.width
                                if (themeManager)
                                    themeManager.applyTheme(item)
                            }
                        }
                    }
                }
                RowLayout {
                    width: parent.width
                    visible: card.docView === 0
                    Item { Layout.fillWidth: true; height: 1 }
                    Button {
                        text: "复制代码"
                        flat: true
                        onClicked: appClipboard.setText(card.exampleCode)
                    }
                }
                Rectangle {
                    width: parent.width
                    visible: card.docView === 0
                    height: codeTextArea.height + 12
                    color: themeManager.codeBlockBackground
                    radius: themeManager.docCardRadius
                    border.width: 1
                    border.color: themeManager.borderColor
                    clip: true

                    // 不用内层 ScrollView，代码块高度随内容增高，整页仅由外层 Flickable 滚动，避免滚轮冲突
                    TextArea {
                        id: codeTextArea
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 6
                        text: card.exampleCode
                        readOnly: true
                        font.pixelSize: 12
                        font.family: "Consolas, Courier New, monospace"
                        color: themeManager.codeBlockText
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        background: Item {}
                        topPadding: 6
                        bottomPadding: 6
                        leftPadding: 6
                        rightPadding: 6
                        height: Math.max(64, contentHeight + topPadding + bottomPadding)
                    }
                }
                Item {
                    width: parent.width
                    height: Math.max(100, docPropsCol.implicitHeight)
                    visible: card.docView === 1
                    clip: true
                    Column {
                        id: docPropsCol
                        width: parent.width
                        spacing: 6
                        Text {
                            text: "主要属性"
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: themeManager.textColor
                        }
                        Text {
                            text: (card.title !== "" ? "标题： " + card.title + "\n" : "")
                                  + (card.description !== "" ? "说明： " + card.description + "\n" : "")
                            font.pixelSize: 12
                            color: themeManager.secondaryTextColor
                            wrapMode: Text.WordWrap
                            width: parent.width
                        }
                        Text {
                            text: "（此面板为属性示意；详细成员请查阅对应 QML/文档。）"
                            font.pixelSize: 12
                            color: themeManager.borderColor
                            width: parent.width
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                Connections {
                    target: themeManager
                    function onDarkModeChanged() {
                        if (previewContentLoader.item)
                            themeManager.applyTheme(previewContentLoader.item)
                    }
                }
            }
        }
    }
    
    // 基础核心组件预览
    Component {
        id: cardPreview
        Column {
            id: cardDemoCol
            spacing: 8
            width: 360
            property int lineCount: 1
            property bool hasTitle: true
            Text {
                width: parent.width
                font.pixelSize: 11
                color: themeManager.secondaryTextColor
                wrapMode: Text.WordWrap
                text: "点击改变标题/行数：Card 高度由首子项（此处 Column）implicit 撑开，勿与定高 + 内容打架。"
            }
            Row {
                id: cardDemoBtns
                spacing: 6
                Button {
                    text: "切换标题"
                    onClicked: cardDemoCol.hasTitle = !cardDemoCol.hasTitle
                }
                Button {
                    text: "加行"
                    onClicked: cardDemoCol.lineCount = Math.min(4, cardDemoCol.lineCount + 1)
                }
                Button {
                    text: "减行"
                    onClicked: cardDemoCol.lineCount = Math.max(0, cardDemoCol.lineCount - 1)
                }
            }
            Card {
                width: parent.width
                title: cardDemoCol.hasTitle ? "可点击演示" : ""
                Column {
                    id: cardInnerCol
                    spacing: 4
                    width: parent.width
                    Repeater {
                        model: (cardDemoCol.lineCount < 1) ? 1 : cardDemoCol.lineCount
                        Text {
                            text: (cardDemoCol.lineCount < 1)
                                  ? "（0 行：仅占位，点「加行」增加子项。）"
                                  : ("子项 " + (index + 1) + "  ·  font / 颜色随 applyTheme")
                            width: parent.width
                            font.pixelSize: 13
                            color: themeManager.textColor
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
    
    Component {
        id: numberBoxPreview
        Column {
            spacing: 10
            width: 280
            Text {
                text: "左：滑条→整数 (decimals: 0)；右下：步进 0.01 的小数"
                width: parent.width
                font.pixelSize: 12
                color: themeManager.textColor
                wrapMode: Text.WordWrap
            }
            Slider {
                id: nbSlider
                width: parent.width
                from: 0
                to: 100
                stepSize: 1
                value: 50
            }
            NumberBox {
                width: 260
                label: "整数"
                decimals: 0
                value: nbSlider.value
                minimum: 0
                maximum: 100
                stepSize: 1
            }
            NumberBox {
                width: 260
                label: "小数 2 位 + 后缀"
                decimals: 2
                value: 1.25
                minimum: 0
                maximum: 9.99
                stepSize: 0.01
                suffix: "V"
            }
        }
    }
    
    Component {
        id: iconComponentPreview
        IconComponent {
            width: 48
            height: 48
            iconName: "📊"
            iconSize: 32
        }
    }
    
    Component {
        id: textDisplayPreview
        TextDisplay {
            width: 200
            height: 60
            label: "显示文本"
            text: "示例文本内容"
            bold: true
        }
    }
    
    Component {
        id: switchComponentPreview
        SwitchComponent {
            width: 200
            height: 40
            label: "启用功能"
            checked: true
        }
    }

    Component {
        id: labeledComboBoxPreview
        LabeledComboBox {
            width: 240
            height: 60
            label: "载气"
            model: ["氦气", "氮气", "氩气"]
            currentIndex: 0
        }
    }

    Component {
        id: groupBoxPreview
        GroupBox {
            width: 400
            height: 200
            title: "方法参数"
            Text {
                text: "组内可放置任意子项"
                color: themeManager.textColor
            }
        }
    }

    Component {
        id: expanderPreview
        Expander {
            width: 400
            height: 220
            title: "高级选项"
            expanded: true
            Text {
                text: "展开后可见的说明或表单"
                color: themeManager.textColor
            }
        }
    }

    Component {
        id: scrollViewerPreview
        ScrollViewer {
            width: 400
            height: 200
            Column {
                width: parent.width
                Repeater {
                    model: 20
                    Text {
                        text: "可滚动行 " + (index + 1)
                        color: themeManager.textColor
                        width: parent.width
                    }
                }
            }
        }
    }

    Component {
        id: snackbarPreview
        Item {
            id: snBoard
            width: 400
            height: 220
            property string actionHint: ""
            Snackbar {
                id: sbar
                anchors.fill: parent
            }
            Column {
                z: 1
                width: parent.width
                spacing: 6
                Text {
                    width: parent.width
                    font.pixelSize: 11
                    color: themeManager.secondaryTextColor
                    wrapMode: Text.WordWrap
                    text: "当前条显示中再点「入队 3 条」会排入队；看「未上屏」计数。与 InfoBar 分工见 InfoBar 卡片说明。"
                }
                Row {
                    width: parent.width
                    spacing: 6
                    Button {
                        text: "单条"
                        onClicked: {
                            snBoard.actionHint = ""
                            sbar.show("单条 3.2s 后结束", "", null)
                        }
                    }
                    Button {
                        text: "入队 3 条"
                        onClicked: {
                            snBoard.actionHint = ""
                            sbar.clearQueue()
                            sbar.show("队列 1/3", "", null)
                            sbar.show("队列 2/3", "", null)
                            sbar.show("队列 3/3 完", "", null)
                        }
                    }
                    Button {
                        text: "入队+撤消"
                        onClicked: {
                            snBoard.actionHint = ""
                            sbar.clearQueue()
                            sbar.show("可点撤消", "撤消", function() { snBoard.actionHint = "已点撤消" })
                        }
                    }
                }
                Row {
                    spacing: 6
                    Button {
                        text: "清空待播"
                        onClicked: {
                            snBoard.actionHint = ""
                            sbar.clearQueue()
                        }
                    }
                }
                Text {
                    font.pixelSize: 10
                    color: themeManager.secondaryTextColor
                    width: parent.width
                    text: "未上屏(队列): " + sbar.queueLength + (snBoard.actionHint !== "" ? ("  ·  " + snBoard.actionHint) : "")
                }
            }
        }
    }

    Component {
        id: emptyStatePreview
        EmptyState {
            width: 360
            title: "暂无运行序列"
            message: "创建或导入方法后再开始进样"
            actionLabel: "新建方法"
        }
    }

    Component {
        id: loadingOverlayPreview
        Item {
            width: 320
            height: 160
            Rectangle {
                anchors.fill: parent
                color: themeManager.surfaceColor
                border.width: 1
                border.color: themeManager.borderColor
                radius: 4
            }
            LoadingOverlay {
                anchors.fill: parent
                active: true
                label: "采集数据…"
            }
        }
    }

    Component {
        id: unitTextFieldPreview
        UnitTextField {
            width: 280
            label: "流动相流速"
            text: "1.0"
            unit: "mL/min"
            errorText: "超过方法设定上限 2.0"
        }
    }

    Component {
        id: searchFieldPreview
        Column {
            spacing: 6
            width: 300
            SearchField {
                id: sfp
                width: 300
                placeholderText: "回车提交搜索…"
                onCommitted: commitHint.text = "已提交: " + sfp.text
            }
            Text {
                id: commitHint
                color: themeManager.secondaryTextColor
                font.pixelSize: 11
            }
        }
    }

    Component {
        id: dateTimeFieldPreview
        DateTimeField {
            width: 300
            label: "进样时间"
            text: "2026-04-24 10:30:00"
            errorText: "与序列窗口重叠"
        }
    }

    Component {
        id: formErrorLinePreview
        Column {
            spacing: 6
            width: 300
            Text {
                width: parent.width
                font.pixelSize: 11
                color: themeManager.secondaryTextColor
                wrapMode: Text.WordWrap
                text: "独立一行；与 UnitTextField/DateTimeField 内嵌 error 二选一或并用。"
            }
            FormErrorLine {
                width: parent.width
                text: "m/z 必须在 50—2000 之间"
            }
        }
    }

    Component {
        id: validationSummaryPreview
        Item {
            id: vsumRoot
            width: 400
            property bool submitted: false
            Column {
                width: parent.width
                spacing: 8
                Text {
                    width: parent.width
                    font.pixelSize: 11
                    color: themeManager.secondaryTextColor
                    wrapMode: Text.WordWrap
                    text: "点「模拟提交」同时触发字段 error 与下方摘要；点「清除」恢复。"
                }
                UnitTextField {
                    width: parent.width
                    label: "A 相 %"
                    text: "105"
                    errorText: (vsumRoot.submitted && (parseFloat(text) > 100 || parseFloat(text) < 0)) ? "0–100 之间" : ""
                }
                ValidationSummary {
                    width: parent.width
                    title: "保存前检查"
                    messages: vsumRoot.submitted ? [ "序列第 3 行缺少样品名", "梯度未平衡" ] : []
                }
                Row {
                    spacing: 8
                    Button {
                        text: "模拟提交"
                        onClicked: vsumRoot.submitted = true
                    }
                    Button {
                        text: "清除"
                        onClicked: vsumRoot.submitted = false
                    }
                }
            }
        }
    }

    Component {
        id: connectionStatusBarPreview
        Column {
            spacing: 6
            width: 500
            Text {
                width: parent.width
                font.pixelSize: 10
                color: themeManager.secondaryTextColor
                text: "disconnected → reconnecting → connected / readonly / simulation"
            }
            ConnectionStatusBar { width: parent.width; state: "disconnected"; detail: "未检测到仪器" }
            ConnectionStatusBar { width: parent.width; state: "reconnecting"; detail: "第 2 次重试…" }
            ConnectionStatusBar { width: parent.width; state: "connected"; detail: "192.168.0.10" }
            ConnectionStatusBar { width: parent.width; state: "readonly"; detail: "当前为只读会话" }
            ConnectionStatusBar { width: parent.width; state: "simulation"; detail: "无硬件" }
        }
    }

    Component {
        id: navigationViewPreview
        NavigationView {
            width: 240
            height: 300
            items: [
                { icon: "📦", title: "基础组件" },
                { icon: "⚡", title: "进阶组件" },
                { icon: "🔬", title: "仪器组件" },
                { icon: "🔧", title: "辅助组件" }
            ]
        }
    }
    
    Component {
        id: paginationPreview
        Pagination {
            width: 400
            height: 40
            pageCount: 5
            currentPage: 2
        }
    }
    
    Component {
        id: tableViewPreview
        TableView {
            width: 600
            height: 300
            headers: ["序号", "名称", "数值", "状态"]
            rows: [
                ["1", "参数1", "100", "正常"],
                ["2", "参数2", "200", "警告"],
                ["3", "参数3", "300", "正常"],
                ["4", "参数4", "400", "异常"]
            ]
        }
    }
    
    Component {
        id: digitalMeterPreview
        DigitalMeter {
            width: 200
            height: 120
            label: "温度"
            value: 75
            minimum: 0
            maximum: 100
            unit: "°C"
        }
    }

    Component {
        id: dataStatisticsPreview
        DataStatistics {
            width: 400
            height: 300
            title: "标样统计"
            statistics: { "total": 100, "average": 25.3, "variance": 12.5, "rSquared": 0.9856 }
        }
    }

    Component {
        id: dialogPreview
        Item {
            width: 400
            height: 220
            Dialog {
                anchors.fill: parent
                title: "确认"
                message: "是否执行当前操作？"
                visible: true
                primaryButtonText: "确定"
                secondaryButtonText: "取消"
            }
        }
    }

    Component {
        id: infoBarPreview
        Item {
            width: 400
            height: 120
            Column {
                width: parent.width
                spacing: 8
                Button {
                    text: "显示 InfoBar（约 3s 后自动消失）"
                    onClicked: {
                        bar.show("已保存并同步至本机", "success", 3000)
                    }
                }
                InfoBar {
                    id: bar
                    width: parent.width
                    message: ""
                    type: "info"
                    visible: false
                }
            }
        }
    }

    Component {
        id: progressBarPreview
        ProgressBar {
            width: 400
            height: 60
            label: "序列进样"
            value: 65
            minimum: 0
            maximum: 100
        }
    }

    Component {
        id: contextMenuPreview
        Item {
            width: 400
            height: 240

            Text {
                anchors.top: parent.top
                text: "点击下方按钮在局部弹出菜单"
                color: themeManager.secondaryTextColor
            }

            Button {
                id: showMenuButton
                anchors.centerIn: parent
                text: "显示 ContextMenu"
                onClicked: {
                    ctxMenu.show(
                        showMenuButton.x,
                        showMenuButton.y + showMenuButton.height + 4,
                        [
                            { text: "复制", action: function() {} },
                            { text: "重命名", action: function() {} },
                            { text: "删除", action: function() {} }
                        ]
                    )
                }
            }

            ContextMenu {
                id: ctxMenu
                anchors.fill: parent
            }
        }
    }

    Component {
        id: tabbedStackPreview
        TabbedStack {
            width: 400
            height: 220
            tabLabels: ["TIC", "峰表", "方法"]
            Text {
                text: "主曲线视图"
                color: themeManager.textColor
            }
            Text {
                text: "峰列表（演示）"
                color: themeManager.textColor
            }
            Text {
                text: "MRM_2026"
                color: themeManager.textColor
            }
        }
    }

    Component {
        id: breadcrumbBarPreview
        BreadcrumbBar {
            width: 400
            segments: ["仪器", "方法编辑", "MRM"]
        }
    }

    Component {
        id: pageHeaderPreview
        PageHeader {
            width: 400
            title: "方法编辑"
            subtitle: "草稿 · 未保存"
            Button {
                text: "保存"
            }
            Button {
                text: "运行"
            }
        }
    }

    Component {
        id: appDrawerPreview
        Item {
            width: 400
            height: 260
            Rectangle {
                anchors.fill: parent
                color: themeManager.backgroundColor
                border.color: themeManager.borderColor
                border.width: 1
                radius: 4
            }
            Text {
                anchors.centerIn: parent
                text: "主工作区"
                color: themeManager.textColor
            }
            Button {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 8
                text: "打开侧栏"
                onClicked: ad.open()
            }
            AppDrawer {
                id: ad
                anchors.fill: parent
                Text {
                    text: "▪ 本地方法"
                    color: themeManager.textColor
                    width: parent.width
                    leftPadding: 12
                    topPadding: 12
                }
                Text {
                    text: "▪ 共享库"
                    color: themeManager.textColor
                    width: parent.width
                    leftPadding: 12
                }
            }
        }
    }

    Component {
        id: descriptionListPreview
        DescriptionList {
            width: 360
            rows: [
                { "label": "仪器", "value": "LC-MS-01" },
                { "label": "离子源", "value": "ESI+" },
                { "label": "方法版本", "value": "v3.2 草稿" }
            ]
        }
    }

    Component {
        id: simpleTreeViewPreview
        SimpleTreeView {
            width: 280
            height: 200
        }
    }

    Component {
        id: badgePreview
        Row {
            width: 400
            height: 32
            spacing: 8
            Badge {
                text: "3"
                variant: "error"
            }
            Badge {
                text: "新"
                variant: "primary"
            }
            Badge {
                text: "v2"
                variant: "default"
            }
        }
    }

    Component {
        id: appMessageBoxPreview
        Item {
            id: msgHost
            width: 400
            height: 280
            AppMessageBox {
                id: amb
                parent: msgHost
                anchors.centerIn: parent
                title: "保存方法"
                message: "当前有未保存修改，是否保存？"
                standardButtons: 2
            }
            Button {
                anchors.top: parent.top
                text: "打开消息框"
                onClicked: amb.open()
            }
        }
    }

    Component {
        id: themedInfoTipPreview
        Row {
            width: 400
            height: 40
            spacing: 8
            Text {
                text: "锥孔电压"
                color: themeManager.textColor
                font.pixelSize: 14
            }
            ThemedInfoTip {
                tip: "建议按厂家推荐范围设置，避免信号饱和或碎裂不足。"
            }
        }
    }
    
    // 仪器专属组件预览
    Component {
        id: realTimeChartPreview
        RealTimeChart {
            width: 600
            height: 400
            title: "实时数据"
            xAxisLabel: "时间 (s)"
            yAxisLabel: "数值"
        }
    }

    Component {
        id: massSpectrumViewPreview
        MassSpectrumView {
            width: 500
            height: 300
            title: "质谱（演示）"
        }
    }

    Component {
        id: peakTablePreview
        PeakTable { width: 560; height: 200 }
    }

    Component {
        id: sequenceTablePreview
        SequenceTable { width: 640; height: 220 }
    }

    Component {
        id: methodSummaryBarPreview
        MethodSummaryBar { width: 600; height: 56 }
    }

    Component {
        id: wellPlateViewPreview
        WellPlateView { width: 360; height: 160 }
    }

    Component {
        id: fluidSchematicPreview
        FluidSchematic { width: 520; height: 72 }
    }

    Component {
        id: instrumentStatusGridPreview
        InstrumentStatusGrid { width: 400; height: 120 }
    }

    Component {
        id: runControlBarPreview
        RunControlBar { width: 600; height: 64; runStateText: "就绪"; remainingText: "25:00" }
    }

    Component {
        id: alarmListPreview
        AlarmList { width: 400; height: 160 }
    }

    Component {
        id: alertBarPreview
        Item {
            width: 400
            height: 48
            AlertBar { width: parent.width; height: 40; message: "侧板温度偏高，已限流"; level: "warn" }
        }
    }

    Component {
        id: auditLogTablePreview
        AuditLogTable { width: 600; height: 260 }
    }
    
    Component {
        id: vacuumMonitorPreview
        VacuumMonitor {
            width: 300
            height: 200
            vacuumValue: 1e-6
            threshold: 1e-5
        }
    }
    
    Component {
        id: ionSourceStatusPreview
        IonSourceStatus {
            width: 300
            height: 250
            ionSourceOn: true
            temperature: 200
            voltage: 3500
            sourceType: "ESI"
        }
    }
    
    Component {
        id: gradientProgramPreview
        GradientProgram {
            width: 600
            height: 400
            title: "色谱梯度程序"
        }
    }
    
    // 辅助优化组件预览
    Component {
        id: themeManagerPreview
        Column {
            width: 300
            height: 200
            spacing: 16
            Text {
                width: parent.width
                font.pixelSize: 11
                color: themeManager.secondaryTextColor
                wrapMode: Text.WordWrap
                text: "与主窗口顶栏使用同一 ThemeManager 时，全应用与下列按钮切换一致。仅卡片内自测时可单独 id。"
            }
            Text {
                text: "主题管理示例"
                font.pixelSize: 16
                color: themeManager.textColor
            }
            Button {
                id: button
                text: themeManager.darkMode ? "切换到浅色主题" : "切换到深色主题"
                
                background: Rectangle {
                    color: themeManager.surfaceColor
                    border.color: themeManager.borderColor
                    border.width: 1
                    radius: 4
                }
                
                contentItem: Text {
                    text: button.text
                    color: themeManager.textColor
                    font.pixelSize: 14
                }
                
                onClicked: {
                    themeManager.toggleTheme()
                }
            }
        }
    }
    
    Component {
        id: touchAdapterPreview
        Column {
            width: 400
            spacing: 8
            Text {
                width: parent.width
                font.pixelSize: 11
                color: themeManager.secondaryTextColor
                wrapMode: Text.WordWrap
                text: "开发机多为鼠标；产线请用实机验收触控热区，勿依赖控制台 pinch 日志。"
            }
            TouchAdapter {
                width: 400
                height: 240
            }
        }
    }
    
    // 与 MainWindow 共用 themeManager 时，界面颜色由绑定自动更新；主窗口仍会调用，保留以兼容
    function updateTheme() { }
}