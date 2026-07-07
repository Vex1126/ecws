import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.MethodLibrary 1.0
import ec.ExperimentsSeq 1.0

Popup {
    id: root

    signal methodSelected(string methodId, string name)
    signal moduleSelected(string moduleId, string name)

    property string searchQuery: ""
    property string selectedCategory: "all"
    property var methodResults: []

    readonly property color fgColor: EsDialogTheme.fgColor
    readonly property color mutedColor: EsDialogTheme.mutedColor
    readonly property color borderColor: EsDialogTheme.borderColor
    readonly property color primaryColor: EsDialogTheme.primaryColor
    readonly property color primaryTint: EsDialogTheme.primaryTint
    readonly property color accentColor: EsDialogTheme.accentColor
    readonly property color mutedBg: EsDialogTheme.mutedBg
    readonly property real iconStrokeWidth: EsDialogTheme.iconStrokeWidth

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
            description: qsTr("设定旋转圆盘电极转速，支持启停与分阶段转速控制")
        }
    ]

    readonly property int moduleCardHeight: 144
    readonly property int moduleCardPadding: 10
    readonly property int moduleIconGap: 6
    readonly property int moduleTitleHeight: 34
    readonly property int moduleTitleDescGap: 4
    readonly property int moduleDescHeight: 32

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
        case "accent": return EsDialogTheme.accentColor
        case "warning": return "#FF7D00"
        case "secondary": return "#6B7C8F"
        case "success": return "#52C41A"
        default: return EsDialogTheme.primaryColor
        }
    }

    function moduleIconBg(colorKey) {
        switch (colorKey) {
        case "accent": return EsDialogTheme.accentTint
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
        default: return EsDialogTheme.primaryTint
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

    Overlay.modal: Rectangle { color: EsDialogTheme.overlayDimHeavy }

    background: Rectangle {
        radius: EsDialogTheme.dialogRadius
        color: EsDialogTheme.dialogBg
        border.width: 1
        border.color: EsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        EsDialogHeader {
            title: qsTr("添加步骤")
            subtitle: qsTr("从方法库选择实验方法或序列模块")
            onCloseClicked: root.close()
        }

        EsDialogSeparator {}

        Flickable {
            id: bodyScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: bodyCol.implicitHeight

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: bodyCol
                width: parent.width
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 24

                EsAddStepModuleGrid { host: root }

                EsAddStepSpecialSections {
                    host: root
                    layoutWidth: bodyCol.width
                }

                EsAddStepMethodLibrarySection {
                    host: root
                    layoutWidth: bodyCol.width
                }
            }
        }

        EsDialogSeparator {}

        EsDialogFooter {
            primaryVisible: false
            onCancelClicked: root.close()
        }
    }
}
