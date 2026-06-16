import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

/**
 * 实验方法库 — 对齐 doc/雷磁电化学工作站-20260609 MethodLibrary.tsx
 */
Item {
    id: root

    signal backRequested()

    property string searchQuery: ""
    property string selectedCategory: "all"
    property string viewMode: "all"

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

    function refreshFilteredMethods() {
        filteredMethods = MethodLibraryStore.filteredMethods(searchQuery, selectedCategory, viewMode)
    }

    function applyViewMode(mode) {
        if (selectedCategory !== "all")
            selectedCategory = "all"
        viewMode = mode
    }

    property var filteredMethods: []

    Connections {
        target: MethodLibraryStore
        function onCustomMethodsChanged() { root.refreshFilteredMethods() }
        function onFavoritesChanged() { root.refreshFilteredMethods() }
    }

    function syncViewModeCombo() {
        for (var i = 0; i < viewModeCombo.model.length; ++i) {
            if (viewModeCombo.model[i].value === viewMode) {
                viewModeCombo.currentIndex = i
                break
            }
        }
    }

    onSearchQueryChanged: refreshFilteredMethods()
    onSelectedCategoryChanged: refreshFilteredMethods()
    onViewModeChanged: {
        refreshFilteredMethods()
        syncViewModeCombo()
    }

    Component.onCompleted: refreshFilteredMethods()

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
            id: contentColumn
            width: Math.min(flick.width - 48, 1400)
            x: Math.max(24, (flick.width - width) / 2)
            topPadding: 24
            bottomPadding: 24
            spacing: 24

            // ── 头部：对齐 MethodLibrary.tsx flex items-center gap-3 ──
            Item {
                width: parent.width
                height: headerBar.implicitHeight

                RowLayout {
                    id: headerBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    RowLayout {
                        spacing: 12

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            radius: 8
                            color: backMouse.containsMouse ? "#F5F5F5" : "transparent"

                            SVG {
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                iconName: "chevronLeft"
                                iconColor: "#1D2129"
                                strokeWidth: 1.5
                            }

                            MouseArea {
                                id: backMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.backRequested()
                            }
                        }

                        ColumnLayout {
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 4

                            Label {
                                text: qsTr("实验方法库")
                                font.pixelSize: 18
                                font.weight: Font.Medium
                                color: "#1D2129"
                            }

                            Label {
                                text: qsTr("电化学实验方法模板与自定义方法管理")
                                font.pixelSize: 14
                                color: "#86909C"
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: createRow.implicitWidth + 32
                        Layout.preferredHeight: 36
                        radius: 8
                        color: createMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue

                        Row {
                            id: createRow
                            anchors.centerIn: parent
                            spacing: 8

                            SVG {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "plus"
                                iconColor: "#FFFFFF"
                                strokeWidth: 1.5
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("新建方法")
                                font.pixelSize: 14
                                color: "#FFFFFF"
                            }
                        }

                        MouseArea {
                            id: createMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: createDialog.open()
                        }
                    }
                }
            }

            // ── 统计卡片 ──
            GridLayout {
                width: parent.width
                columns: width >= 768 ? 4 : 1
                columnSpacing: 16
                rowSpacing: 16

                MlStatCard {
                    Layout.fillWidth: true
                    label: qsTr("系统方法")
                    value: String(MethodLibraryStore.systemMethodCount)
                    iconName: "lock"
                    iconBgColor: "#1A206DB1"
                    iconColor: Theme.inesaPrimaryBlue
                    clickable: true
                    onClicked: root.applyViewMode("system")
                }

                MlStatCard {
                    Layout.fillWidth: true
                    label: qsTr("自定义方法")
                    value: String(MethodLibraryStore.customMethodCount)
                    iconName: "flaskConical"
                    iconBgColor: "#1A59B7BE"
                    iconColor: "#59B7BE"
                    clickable: true
                    onClicked: root.applyViewMode("custom")
                }

                MlStatCard {
                    Layout.fillWidth: true
                    label: qsTr("收藏夹")
                    value: String(MethodLibraryStore.favoriteCount)
                    useStarIcon: true
                    iconBgColor: "#1AFF7D00"
                    iconColor: "#FF7D00"
                    clickable: true
                    onClicked: root.applyViewMode("favorites")
                }

                MlStatCard {
                    Layout.fillWidth: true
                    label: qsTr("总计")
                    value: String(MethodLibraryStore.totalMethodCount)
                    iconName: "flaskConical"
                    iconBgColor: "#1A52C41A"
                    iconColor: "#52C41A"
                    clickable: true
                    onClicked: root.applyViewMode("all")
                }
            }

            // ── 搜索和筛选 ──
            Rectangle {
                width: parent.width
                radius: 8
                color: "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"
                implicitHeight: filterColumn.implicitHeight + 32

                Column {
                    id: filterColumn
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 16

                    RowLayout {
                        width: parent.width
                        spacing: 16

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: 8
                            color: "#FFFFFF"
                            border.width: 1
                            border.color: "#E8E8E8"

                            SVG {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "search"
                                iconColor: "#86909C"
                                strokeWidth: 1.5
                            }

                            TextField {
                                anchors.fill: parent
                                anchors.leftMargin: 36
                                anchors.rightMargin: 12
                                placeholderText: qsTr("搜索方法名称...")
                                text: root.searchQuery
                                font.pixelSize: 14
                                background: Item {}
                                onTextChanged: root.searchQuery = text
                            }
                        }

                        Row {
                            spacing: 8

                            SVG {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "slidersH"
                                iconColor: "#86909C"
                                strokeWidth: 1.5
                            }

                            ComboBox {
                                id: viewModeCombo
                                anchors.verticalCenter: parent.verticalCenter
                                width: 160
                                font.pixelSize: 14
                                model: [
                                    { label: qsTr("全部方法"), value: "all" },
                                    { label: qsTr("系统方法"), value: "system" },
                                    { label: qsTr("自定义方法"), value: "custom" },
                                    { label: "⭐ " + qsTr("收藏夹"), value: "favorites" }
                                ]
                                textRole: "label"
                                valueRole: "value"
                                Component.onCompleted: {
                                    for (var i = 0; i < model.length; ++i) {
                                        if (model[i].value === root.viewMode) {
                                            currentIndex = i
                                            break
                                        }
                                    }
                                }
                                onActivated: root.applyViewMode(currentValue)
                            }
                        }
                    }

                    Flow {
                        width: parent.width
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
                }
            }

            // ── 方法列表 ──
            Rectangle {
                width: parent.width
                radius: 8
                color: "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"
                implicitHeight: listColumn.implicitHeight + 40

                Column {
                    id: listColumn
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 16

                    Row {
                        spacing: 8

                        MlStarIcon {
                            visible: root.viewMode === "favorites"
                            filled: true
                            size: 20
                            color: "#FF7D00"
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (root.viewMode === "favorites" ? qsTr("收藏夹") : qsTr("方法清单"))
                                   + " (" + filteredMethods.length + ")"
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            color: "#1D2129"
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 12
                        visible: filteredMethods.length > 0

                        Repeater {
                            model: root.filteredMethods

                            delegate: MlMethodRow {
                                required property var modelData
                                readonly property string methodId: String(modelData.id || "")
                                width: parent.width
                                methodData: modelData
                                isFavorite: {
                                    var favs = MethodLibraryStore.favorites
                                    return favs.indexOf(methodId) !== -1
                                }
                                onFavoriteToggled: MethodLibraryStore.toggleFavorite(methodId)
                                onViewRequested: editorDialog.openForMethod(modelData, true)
                                onEditRequested: editorDialog.openForMethod(modelData, false)
                                onCopyRequested: {
                                    MethodLibraryStore.copyCustomMethod(String(modelData.id || ""))
                                }
                                onDeleteRequested: {
                                    MethodLibraryStore.deleteCustomMethod(String(modelData.id || ""))
                                }
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: 160
                        visible: filteredMethods.length === 0

                        Column {
                            anchors.centerIn: parent
                            spacing: 16

                            SVG {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 64
                                height: 64
                                iconName: "flaskConical"
                                iconColor: "#86909C"
                                strokeWidth: 1.0
                                opacity: 0.3
                            }

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("未找到匹配的方法")
                                font.pixelSize: 14
                                color: "#86909C"
                            }
                        }
                    }
                }
            }
        }
    }

    MlCreateMethodDialog {
        id: createDialog
        parent: Overlay.overlay
        systemMethods: MethodLibraryStore.systemMethods()
        onCreateRequested: function(baseMethodId, name, nameEn) {
            MethodLibraryStore.createCustomMethod(baseMethodId, name, nameEn)
        }
    }

    MlMethodEditorDialog {
        id: editorDialog
        parent: Overlay.overlay
        onSaveRequested: function(parameters) {
            console.log("[MethodLibrary] save parameters:", JSON.stringify(parameters))
        }
    }
}
