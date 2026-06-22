import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../qml-components/lib_filter"
import "../qml-components/lib_nav"

Item {
    id: root

    property int currentNavIndex: 0
    // 与 ms01figma ComponentLibrary.tsx 左侧分类顺序一致：DesignCatalog 设计命名 50 项按场景拆分计数（不含扩展 31 项）
    readonly property var navCategoryKeys: [
        "lib_input", "lib_table", "lib_nav", "lib_dialog", "lib_data", "lib_filter", "lib_form", "lib_instrument"
    ]
    readonly property var pageTitles: [
        "基础输入控件 Basic input (11)",
        "数据表格与列表 Tables & lists (4)",
        "导航与布局 Navigation & layout (8)",
        "对话框与弹窗 Dialogs & popups (7)",
        "数据展示组件 Data display (6)",
        "筛选与搜索 Filter & search (4)",
        "表单组件 Form (4)",
        "仪器专用组件 Instrument (6)"
    ]

    width: parent.width
    height: parent.height

    ThemeManager {
        id: appTheme
    }

    // 引入 FluentUI 后设置 fluentTheme: FluTheme，与 INESA 主色/深浅同步
    FluentThemeBridge {
        id: _fluentThemeBridge
        themeManager: appTheme
        fluentTheme: null
    }

    Component.onCompleted: {
        appTheme.darkMode = false
        appTheme.primaryColor = "#206DB1"
        navigationPanel.currentIndex = currentNavIndex
    }

    Row {
        anchors.fill: parent

        ColumnLayout {
            id: navColumn
            width: 280
            height: parent.height
            spacing: 0

            NavigationView {
                id: navigationPanel
                Layout.fillWidth: true
                Layout.fillHeight: true
                backgroundColor: appTheme.navSidebarBackground
                itemColor: appTheme.surfaceColor
                selectedColor: appTheme.primaryColor
                textColor: appTheme.textColor
                selectedItemTextColor: "#ffffff"
                items: [
                    { icon: "☰", title: "基础输入控件 (11)" },
                    { icon: "▤", title: "数据表格与列表 (4)" },
                    { icon: "⌗", title: "导航与布局 (8)" },
                    { icon: "⌕", title: "对话框与弹窗 (7)" },
                    { icon: "◫", title: "数据展示 (6)" },
                    { icon: "◎", title: "筛选与搜索 (4)" },
                    { icon: "≡", title: "表单组件 (4)" },
                    { icon: "⌬", title: "仪器专用组件 (6)" }
                ]
                onItemClicked: function (idx) {
                    root.currentNavIndex = idx
                    currentPageText.text = pageTitles[idx]
                }
            }

            Rectangle {
                id: sideInfoBlock
                Layout.fillWidth: true
                Layout.preferredHeight: sideInfoText.height + 24
                color: appTheme.primaryColor
                clip: true

                Text {
                    id: sideInfoText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    y: 12
                    color: "#ffffff"
                    font.pixelSize: 12
                    lineHeight: 1.35
                    wrapMode: Text.WordWrap
                    text: "质谱仪上位机 V0.1 — 基于项目实际抽取（与 React 组件库文档同源）。目录口径：设计命名 50 项 + 平台/域扩展 31 项 = 81。左侧顺序与 ComponentLibrary 一致；右侧为实装示例、Figma* 薄预览与文档。"
                }
            }
        }

        Column {
            id: contentArea
            width: parent.width - navColumn.width
            height: parent.height
            spacing: 0

            Rectangle {
                id: headerBar
                width: parent.width
                // 固定高度会导致副标题换行后溢出覆盖下方 Loader，改为随内容增高
                height: Math.max(68, headerRowLayout.implicitHeight + 24)
                color: appTheme.backgroundColor
                z: 2
                clip: true
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: appTheme.borderColor
                }

                RowLayout {
                    id: headerRowLayout
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 12
                    anchors.bottomMargin: 12
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 16

                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.maximumWidth: 520
                        Layout.minimumWidth: 120
                        spacing: 2
                        Text {
                            text: "QML组件库"
                            font.pixelSize: 20
                            font.weight: Font.Bold
                            color: appTheme.textColor
                        }
                        Text {
                            width: parent.width
                            text: "质谱仪上位机 V0.1 · 基于项目实际抽取"
                            font.pixelSize: 12
                            color: appTheme.secondaryTextColor
                            wrapMode: Text.WordWrap
                        }
                    }

                    Rectangle {
                        width: 1
                        height: 36
                        color: appTheme.borderColor
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        id: currentPageText
                        text: pageTitles[0]
                        font.pixelSize: 13
                        color: appTheme.secondaryTextColor
                        Layout.alignment: Qt.AlignVCenter
                        Layout.maximumWidth: 220
                        wrapMode: Text.WordWrap
                    }

                    Item { Layout.fillWidth: true; height: 1 }

                    Item {
                        id: searchWrap
                        Layout.preferredWidth: 360
                        Layout.fillWidth: true
                        Layout.maximumWidth: 480
                        Layout.minimumWidth: 160
                        height: 36
                        Layout.alignment: Qt.AlignVCenter
                        Rectangle {
                            anchors.fill: parent
                            radius: appTheme.docCardRadius
                            color: appTheme.surfaceColor
                            border.width: 1
                            border.color: appTheme.borderColor
                        }
                        Text {
                            id: searchGlyph
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{1F50D}"
                            font.pixelSize: 16
                        }
                        TextField {
                            id: headerSearchField
                            anchors.fill: parent
                            leftPadding: 36
                            rightPadding: 10
                            placeholderText: "搜索组件名称或功能…"
                            verticalAlignment: TextInput.AlignVCenter
                            color: appTheme.textColor
                            placeholderTextColor: appTheme.docMutedLineColor
                            background: Item {}
                        }
                    }

                    Button {
                        id: themeButton
                        text: appTheme.darkMode ? "浅色" : "深色"
                        flat: true
                        contentItem: Text {
                            text: themeButton.text
                            color: appTheme.primaryColor
                            font.pixelSize: 12
                        }
                        onClicked: {
                            appTheme.toggleTheme()
                            updateTheme()
                        }
                    }
                }
            }

            Loader {
                id: contentLoader
                width: parent.width
                height: parent.height - headerBar.height
                asynchronous: false
                sourceComponent: {
                    switch (root.currentNavIndex) {
                    case 0: return page0
                    case 1: return page1
                    case 2: return page2
                    case 3: return page3
                    case 4: return page4
                    case 5: return page5
                    case 6: return page6
                    case 7: return page7
                    default: return page0
                    }
                }
            }
        }
    }

    Component { id: page0; ComponentShowcase { componentType: "lib_input"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page1; ComponentShowcase { componentType: "lib_table"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page2; ComponentShowcase { componentType: "lib_nav"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page3; ComponentShowcase { componentType: "lib_dialog"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page4; ComponentShowcase { componentType: "lib_data"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page5; ComponentShowcase { componentType: "lib_filter"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page6; ComponentShowcase { componentType: "lib_form"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }
    Component { id: page7; ComponentShowcase { componentType: "lib_instrument"; themeManager: appTheme; useHeaderSearch: true; searchText: headerSearchField.text } }

    function updateTheme() {
        headerBar.color = appTheme.backgroundColor
        currentPageText.color = appTheme.secondaryTextColor
        if (contentLoader.item)
            contentLoader.item.updateTheme()
    }
}
