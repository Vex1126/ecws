import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0
import Ms.MethodLibrary 1.0

Popup {
    id: root

    signal methodSelected(string methodId, string name)
    signal moduleSelected(string moduleId, string name)

    property string searchQuery: ""
    property string selectedCategory: "all"
    property var methodResults: []

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color primaryColor: Theme.inesaPrimaryBlue
    readonly property color primaryTint: "#0D206DB1"
    readonly property color accentColor: "#36CFC9"
    readonly property color mutedBg: "#F5F5F5"

    readonly property var categories: [
        "all", "伏安法", "阶跃法", "计时法", "脉冲法",
        "库仑法", "交流法", "阻抗法", "噪声法", "自定义"
    ]

    readonly property var categoryLabels: ({
        "all": qsTr("全部分类"),
        "伏安法": qsTr("伏安法"),
        "阶跃法": qsTr("阶跃法"),
        "计时法": qsTr("计时法"),
        "脉冲法": qsTr("脉冲法"),
        "库仑法": qsTr("库仑法"),
        "交流法": qsTr("交流法"),
        "阻抗法": qsTr("阻抗法"),
        "噪声法": qsTr("噪声法"),
        "自定义": qsTr("自定义")
    })

    readonly property var pretreatmentMethods: [
        {
            id: "PRE-001",
            name: qsTr("开路电位测量"),
            nameEn: "OCP",
            description: qsTr("在开路条件下监测电极电位，待电位稳定后进入下一步骤")
        },
        {
            id: "PRE-002",
            name: qsTr("iR 降补偿"),
            nameEn: "iR Drop Compensation",
            description: qsTr("通过电流中断法或EIS测定溶液电阻，自动补偿欧姆压降")
        }
    ]

    readonly property var electrodeMethods: [
        {
            id: "ELE-001",
            name: qsTr("电极预处理"),
            nameEn: "Electrode Pretreatment",
            description: qsTr("电化学抛光、氧化还原活化或清洁扫描，提升电极表面响应稳定性")
        }
    ]

    readonly property var peripheralMethods: [
        {
            id: "PER-001",
            name: qsTr("旋转电极控制"),
            nameEn: "RDE Speed Control",
            description: qsTr("设定旋转圆盘电极转速，支持启停与多段转速切换")
        }
    ]

    readonly property int moduleCardHeight: 144
    readonly property int moduleCardPadding: 10
    readonly property int moduleIconGap: 6
    readonly property int moduleTitleHeight: 34
    readonly property int moduleTitleDescGap: 4
    readonly property int moduleDescHeight: 32
    readonly property real iconStrokeWidth: 1.75

    function refreshMethodResults() {
        methodResults = MethodLibraryStore.filteredMethods(searchQuery, selectedCategory, "all")
    }

    function resetForm() {
        searchQuery = ""
        selectedCategory = "all"
        refreshMethodResults()
    }

    function moduleColor(colorKey) {
        switch (colorKey) {
        case "accent": return "#36CFC9"
        case "warning": return "#FF7D00"
        case "secondary": return "#6B7C8F"
        case "success": return "#52C41A"
        default: return primaryColor
        }
    }

    function moduleIconBg(colorKey) {
        switch (colorKey) {
        case "accent": return "#1A36CFC9"
        case "warning": return "#1AFF7D00"
        case "secondary": return "#1A6B7C8F"
        case "success": return "#1A52C41A"
        default: return "#1A206DB1"
        }
    }

    function moduleHoverBg(colorKey) {
        switch (colorKey) {
        case "accent": return "#0D36CFC9"
        case "warning": return "#0DFF7D00"
        case "secondary": return "#0D6B7C8F"
        case "success": return "#0D52C41A"
        default: return primaryTint
        }
    }

    function moduleHoverBorder(colorKey) {
        switch (colorKey) {
        case "accent": return "#8036CFC9"
        case "warning": return "#80FF7D00"
        case "secondary": return "#806B7C8F"
        case "success": return "#8052C41A"
        default: return "#80206DB1"
        }
    }

    function pickMethod(method) {
        root.methodSelected(String(method.id),
                            String(method.name) + " (" + String(method.nameEn) + ")")
        root.close()
    }

    onSearchQueryChanged: refreshMethodResults()
    onSelectedCategoryChanged: refreshMethodResults()
    onOpened: resetForm()

    Connections {
        target: MethodLibraryStore
        function onCustomMethodsChanged() { root.refreshMethodResults() }
        function onFavoritesChanged() { root.refreshMethodResults() }
    }

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: parent ? Math.min(896, Math.round(parent.width * 0.9)) : 896
    height: parent ? Math.round(parent.height * 0.8) : 640
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    Overlay.modal: Rectangle { color: "#80000000" }

    background: Rectangle {
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: root.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        // 头部 px-6 py-4
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 16

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: closeBtn.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    text: qsTr("添加步骤")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: root.fgColor
                }

                Label {
                    Layout.fillWidth: true
                    text: qsTr("从方法库选择实验方法或序列模块")
                    font.pixelSize: 14
                    color: root.mutedColor
                }
            }

            Rectangle {
                id: closeBtn
                anchors.right: parent.right
                anchors.top: parent.top
                width: 36
                height: 36
                radius: 8
                color: closeMouse.containsMouse ? root.mutedBg : "transparent"

                SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "close"
                    iconColor: root.mutedColor
                    strokeWidth: root.iconStrokeWidth
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        // 内容 flex-1 overflow-auto p-6
        Flickable {
            id: bodyScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: bodyCol.implicitHeight

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            ColumnLayout {
                id: bodyCol
                width: parent.width
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 24

                // ── 序列模块 mb-6（内容区 p-6 顶边距）──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    Layout.topMargin: 24
                    spacing: 12

                    RowLayout {
                        spacing: 8
                        SVG { width: 20; height: 20; iconName: "zap"; iconColor: root.primaryColor; strokeWidth: root.iconStrokeWidth }
                        Label {
                            text: qsTr("序列模块")
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            color: root.fgColor
                        }
                    }

                    RowLayout {
                        id: modRow
                        Layout.fillWidth: true
                        spacing: 12

                        Repeater {
                            model: ExperimentSequenceStore.sequenceModules()

                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.moduleCardHeight
                                Layout.maximumHeight: root.moduleCardHeight
                                radius: 8
                                border.width: 1
                                property var mod: modelData
                                property color modClr: root.moduleColor(String(mod.color || "primary"))
                                border.color: modMouse.containsMouse
                                    ? root.moduleHoverBorder(String(mod.color || "primary"))
                                    : root.borderColor
                                color: modMouse.containsMouse
                                    ? root.moduleHoverBg(String(mod.color || "primary"))
                                    : "#FFFFFF"

                                Column {
                                    id: modCol
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: root.moduleCardPadding
                                    spacing: 0

                                    Rectangle {
                                        width: 48
                                        height: 48
                                        radius: 8
                                        color: modMouse.containsMouse
                                            ? Qt.rgba(modClr.r, modClr.g, modClr.b, 0.2)
                                            : root.moduleIconBg(String(mod.color || "primary"))

                                        SVG {
                                            anchors.centerIn: parent
                                            width: 24
                                            height: 24
                                            iconName: String(mod.icon || "zap")
                                            iconColor: modClr
                                            strokeWidth: root.iconStrokeWidth
                                        }
                                    }

                                    Item { width: 1; height: root.moduleIconGap }

                                    Label {
                                        width: parent.width
                                        height: root.moduleTitleHeight
                                        text: String(mod.name || "")
                                        font.pixelSize: 14
                                        font.weight: Font.Medium
                                        lineHeight: 1.2
                                        lineHeightMode: Text.ProportionalHeight
                                        color: root.fgColor
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignLeft
                                        verticalAlignment: Text.AlignTop
                                    }

                                    Item { width: 1; height: root.moduleTitleDescGap }

                                    Label {
                                        width: parent.width
                                        height: root.moduleDescHeight
                                        text: String(mod.description || "")
                                        font.pixelSize: 12
                                        lineHeight: 16
                                        lineHeightMode: Text.FixedHeight
                                        color: root.mutedColor
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignLeft
                                        verticalAlignment: Text.AlignTop
                                    }
                                }

                                MouseArea {
                                    id: modMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.moduleSelected(String(mod.id), String(mod.name))
                                        root.close()
                                    }
                                }
                            }
                        }
                    }
                }

                // ── 稳态预处理工序 ──
                EsAddStepSpecialSection {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    gridColumns: bodyCol.width >= 768 ? 2 : 1
                    title: qsTr("稳态预处理工序")
                    iconName: "activity"
                    themeColor: "#722ED1"
                    badgeText: qsTr("预处理")
                    methods: root.pretreatmentMethods
                    onMethodTriggered: function(method) { root.pickMethod(method) }
                }

                // ── 电极活化预处理 ──
                EsAddStepSpecialSection {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    gridColumns: bodyCol.width >= 768 ? 2 : 1
                    title: qsTr("电极活化预处理")
                    iconName: "sparkles"
                    themeColor: "#FA8C16"
                    badgeText: qsTr("活化")
                    methods: root.electrodeMethods
                    onMethodTriggered: function(method) { root.pickMethod(method) }
                }

                // ── 外设联动控制 ──
                EsAddStepSpecialSection {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    gridColumns: bodyCol.width >= 768 ? 2 : 1
                    title: qsTr("外设联动控制")
                    iconName: "rotateCw"
                    themeColor: "#13C2C2"
                    badgeText: qsTr("外设")
                    methods: root.peripheralMethods
                    onMethodTriggered: function(method) { root.pickMethod(method) }
                }

                // ── 实验方法库 ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    Layout.bottomMargin: 24
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        RowLayout {
                            spacing: 8

                            SVG { width: 20; height: 20; iconName: "flaskConical"; iconColor: root.primaryColor; strokeWidth: root.iconStrokeWidth }
                            Label {
                                text: qsTr("实验方法库")
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: root.fgColor
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            Layout.preferredWidth: 256
                            Layout.preferredHeight: 36
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            radius: 8
                            border.width: 1
                            border.color: root.borderColor
                            color: "#FFFFFF"

                            SVG {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "search"
                                iconColor: root.mutedColor
                                strokeWidth: root.iconStrokeWidth
                            }

                            TextField {
                                anchors.fill: parent
                                anchors.leftMargin: 40
                                anchors.rightMargin: 16
                                placeholderText: qsTr("搜索方法...")
                                font.pixelSize: 13
                                color: root.fgColor
                                text: root.searchQuery
                                background: Item {}
                                onTextChanged: root.searchQuery = text
                            }
                        }
                    }

                    // 方法分组快速筛选
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: root.categories

                            delegate: MlCategoryChip {
                                required property var modelData
                                text: root.categoryLabels[modelData] || modelData
                                selected: root.selectedCategory === modelData
                                onTriggered: root.selectedCategory = modelData
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: bodyCol.width >= 768 ? 2 : 1
                        columnSpacing: 12
                        rowSpacing: 12
                        visible: root.methodResults.length > 0

                        Repeater {
                            model: root.methodResults

                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: methRow.implicitHeight + 24
                                radius: 8
                                border.width: 1
                                property var meth: modelData
                                property bool isCustom: String(meth.type || "") === "custom"
                                                    || String(meth.id || "").startsWith("USR-")
                                border.color: isCustom
                                    ? (methMouse.containsMouse ? root.accentColor : "#8036CFC9")
                                    : (methMouse.containsMouse ? root.moduleHoverBorder("primary") : root.borderColor)
                                color: methMouse.containsMouse
                                    ? (isCustom ? "#0D36CFC9" : root.primaryTint)
                                    : "#FFFFFF"

                                RowLayout {
                                    id: methRow
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Rectangle {
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        radius: 8
                                        color: isCustom ? "#1A36CFC9" : "#1A206DB1"

                                        SVG {
                                            anchors.centerIn: parent
                                            width: 20
                                            height: 20
                                            iconName: "flaskConical"
                                            iconColor: isCustom ? root.accentColor : root.primaryColor
                                            strokeWidth: root.iconStrokeWidth
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        RowLayout {
                                            spacing: 8

                                            Label {
                                                text: String(meth.name || "")
                                                font.pixelSize: 14
                                                font.weight: Font.Medium
                                                color: root.fgColor
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }

                                            Rectangle {
                                                visible: isCustom
                                                radius: 4
                                                color: "#1A36CFC9"
                                                border.width: 1
                                                border.color: "#4D36CFC9"
                                                Layout.preferredHeight: 18
                                                Layout.preferredWidth: customTag.implicitWidth + 12

                                                Label {
                                                    id: customTag
                                                    anchors.centerIn: parent
                                                    text: qsTr("自定义")
                                                    font.pixelSize: 10
                                                    color: root.accentColor
                                                }
                                            }
                                        }

                                        Label {
                                            text: {
                                                var code = String(meth.methodCode || "")
                                                if (code.length === 0)
                                                    code = String(meth.id || "")
                                                return code + " • " + String(meth.category || "")
                                            }
                                            font.pixelSize: 12
                                            color: root.mutedColor
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }
                                }

                                MouseArea {
                                    id: methMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.pickMethod(meth)
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 120
                        visible: root.methodResults.length === 0

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 12

                            SVG {
                                Layout.alignment: Qt.AlignHCenter
                                width: 48
                                height: 48
                                iconName: "flaskConical"
                                iconColor: root.mutedColor
                                opacity: 0.3
                                strokeWidth: root.iconStrokeWidth
                            }

                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: qsTr("未找到匹配的方法")
                                font.pixelSize: 14
                                color: root.mutedColor
                            }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        // 底部 px-6 py-4
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 16

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: cancelLabel.implicitWidth + 48
                radius: 8
                color: cancelMouse.containsMouse ? "#80F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: root.borderColor

                Label {
                    id: cancelLabel
                    anchors.centerIn: parent
                    text: qsTr("取消")
                    font.pixelSize: 14
                    color: root.fgColor
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }
    }
}
