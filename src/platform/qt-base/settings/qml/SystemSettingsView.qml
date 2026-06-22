import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: systemSettingsView
    color: Theme.surfaceColor

    property int selectedCategoryIndex: 0

    readonly property var categories: [
        { iconName: "wifi", title: "仪器通信配置", desc: "配置仪器连接参数、通信协议及网络设置", view: "InstrumentCommConfig" },
        { iconName: "database", title: "数据存储配置", desc: "设置数据文件存储路径、备份策略及压缩选项", view: "DataStorageConfig" },
        { iconName: "file", title: "日志设置", desc: "配置系统日志级别、存储位置及保留策略", view: "LogConfig" },
        { iconName: "shield", title: "登录配置", desc: "闲置超时、默认初始密码等登录与安全策略", view: "LoginConfig" },
        { iconName: "monitor", title: "界面设置", desc: "调整界面主题、语言、字体及显示选项", view: "InterfaceConfig" },
        { iconName: "ruler", title: "单位与格式", desc: "设置测量单位、日期时间格式及数值精度", view: "UnitsFormatConfig" },
        { iconName: "cloud", title: "云平台接口", desc: "配置方法库、图谱库等云平台接口", view: "CloudPlatformConfig" },
        { iconName: "gear", title: "高级设置", desc: "配置系统性能、调试选项及安全策略(需管理员权限)", view: "AdvancedConfig" }
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 260
            Layout.fillHeight: true
            color: "#FAFAFA"
            border.color: Theme.borderColor
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacingM
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    Layout.leftMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    text: "系统设置"
                    font.pixelSize: Theme.fontSizeH3
                    font.bold: true
                    color: Theme.textPrimary
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    text: "系统配置服务入口：通信、存储、日志、安全与界面参数统一维护"
                    font.pixelSize: Theme.fontSizeCaption
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                }

                Repeater {
                    model: systemSettingsView.categories

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 72
                        color: index === systemSettingsView.selectedCategoryIndex ? "#E3F2FD" : (navMouseArea.containsMouse ? "#F5F5F5" : "transparent")
                        radius: 4

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12

                            SVG {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                Layout.alignment: Qt.AlignVCenter
                                iconName: modelData.iconName
                                iconColor: index === systemSettingsView.selectedCategoryIndex ? Theme.primaryColor : Theme.textSecondary
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title
                                    font.pixelSize: Theme.fontSizeBody
                                    font.bold: index === systemSettingsView.selectedCategoryIndex
                                    color: index === systemSettingsView.selectedCategoryIndex ? Theme.primaryColor : Theme.textPrimary
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.desc
                                    font.pixelSize: Theme.fontSizeCaption
                                    color: Theme.textSecondary
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                visible: index === systemSettingsView.selectedCategoryIndex
                                text: ">"
                                font.pixelSize: Theme.fontSizeBody
                                color: Theme.primaryColor
                            }
                        }

                        MouseArea {
                            id: navMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: systemSettingsView.selectedCategoryIndex = index
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Theme.surfaceColor

            StackLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacingXL
                currentIndex: systemSettingsView.selectedCategoryIndex

                InstrumentCommConfig { }
                DataStorageConfig { }
                LogConfig { }
                LoginConfig { }
                InterfaceConfig { }
                UnitsFormatConfig { }
                CloudPlatformConfig { }
                AdvancedConfig { }
            }
        }
    }
}
