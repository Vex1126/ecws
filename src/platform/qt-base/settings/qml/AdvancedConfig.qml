import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property bool autoUpdateEnabled: true
    property string maxDataLoadCount: "10"
    property string selfCheckInterval: "24"
    property bool autoCacheCleanup: true

    readonly property string _mod: "advanced"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        autoUpdateEnabled = (s["advanced.auto_update"] || "1") === "1"
        maxDataLoadCount = s["advanced.max_data_load"] || "10"
        selfCheckInterval = s["advanced.self_check_interval"] || "24"
        autoCacheCleanup = (s["advanced.auto_cache_cleanup"] || "1") === "1"
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("advanced.auto_update", autoUpdateEnabled ? "1" : "0")
        databaseManager.setSetting("advanced.max_data_load", maxDataLoadCount)
        databaseManager.setSetting("advanced.self_check_interval", selfCheckInterval)
        databaseManager.setSetting("advanced.auto_cache_cleanup", autoCacheCleanup ? "1" : "0")
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "高级设置"
            font.pixelSize: Theme.fontSizeH3
            font.bold: true
            color: Theme.textPrimary
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            color: "#FFF8E1"
            radius: Theme.radiusSmall

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                SVG {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    iconName: "gear"
                    iconColor: Theme.warningColor
                }
                Text {
                    Layout.fillWidth: true
                    text: "以下设置仅管理员可编辑,修改不当可能影响系统稳定性"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                    wrapMode: Text.WordWrap
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingL
            spacing: Theme.spacingL

            Text {
                Layout.fillWidth: true
                text: "软件更新"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.preferredWidth: 8 }
                FigmaCheckBox {
                    implicitWidth: 8
                    implicitHeight: 8
                    checked: root.autoUpdateEnabled
                    onToggled: root.autoUpdateEnabled = checked
                }
                Text {
                    text: "启用软件自动更新"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
            Text {
                Layout.fillWidth: true
                text: "自动检测并下载软件更新,需重启后生效"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "数据加载"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            FormComboBox {
                Layout.fillWidth: true
                label: "最大同时加载数据数"
                model: ["5", "10", "20", "50"]
                currentIndex: Math.max(0, ["5", "10", "20", "50"].indexOf(root.maxDataLoadCount))
                textRole: ""
                onActivated: function(idx) {
                    root.maxDataLoadCount = ["5", "10", "20", "50"][idx]
                }
            }
            Text {
                Layout.fillWidth: true
                text: "同时打开过多数据文件会占用大量内存"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "仪器自检"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            FormComboBox {
                Layout.fillWidth: true
                label: "自检间隔(小时)"
                model: ["12", "24", "48", "72"]
                currentIndex: Math.max(0, ["12", "24", "48", "72"].indexOf(root.selfCheckInterval))
                textRole: ""
                onActivated: function(idx) {
                    root.selfCheckInterval = ["12", "24", "48", "72"][idx]
                }
            }
            Text {
                Layout.fillWidth: true
                text: "定期执行仪器状态自检以确保正常运行"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "缓存管理"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.preferredWidth: 8 }
                FigmaCheckBox {
                    implicitWidth: 8
                    implicitHeight: 8
                    checked: root.autoCacheCleanup
                    onToggled: root.autoCacheCleanup = checked
                }
                Text {
                    text: "启用缓存自动清理"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingXL
            spacing: Theme.spacingM

            IconButton {
                iconName: "refresh"
                text: "恢复默认"
                backgroundColor: "#757575"
                onClicked: {
                    if (typeof databaseManager !== "undefined" && databaseManager)
                        databaseManager.removeSettingsByModule(root._mod)
                    loadFromDb()
                }
            }
            Item { Layout.fillWidth: true }
            FigmaButton {
                text: "取消"
                onClicked: loadFromDb()
            }
            IconButton {
                iconName: "save"
                text: "应用设置"
                onClicked: {
                    if (saveToDb()) loadFromDb()
                }
            }
        }
    }
}
