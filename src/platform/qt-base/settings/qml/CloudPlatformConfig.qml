import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property bool cloudEnabled: false
    property string serverUrl: "https://cloud.example.com"
    property string apiKey: ""
    property bool methodSyncEnabled: true
    property bool spectrumLibSyncEnabled: true
    property string syncInterval: "24"

    readonly property string _mod: "cloud"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        cloudEnabled = (s["cloud.cloud_enabled"] || "0") === "1"
        serverUrl = s["cloud.server_url"] || "https://cloud.example.com"
        apiKey = s["cloud.api_key"] || ""
        methodSyncEnabled = (s["cloud.method_sync"] || "1") === "1"
        spectrumLibSyncEnabled = (s["cloud.spectrum_sync"] || "1") === "1"
        syncInterval = s["cloud.sync_interval"] || "24"
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("cloud.cloud_enabled", cloudEnabled ? "1" : "0")
        databaseManager.setSetting("cloud.server_url", serverUrl)
        databaseManager.setSetting("cloud.api_key", apiKey)
        databaseManager.setSetting("cloud.method_sync", methodSyncEnabled ? "1" : "0")
        databaseManager.setSetting("cloud.spectrum_sync", spectrumLibSyncEnabled ? "1" : "0")
        databaseManager.setSetting("cloud.sync_interval", syncInterval)
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "云平台接口"
            font.pixelSize: Theme.fontSizeH3
            font.bold: true
            color: Theme.textPrimary
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            Text {
                Layout.fillWidth: true
                text: "连接配置"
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
                    checked: root.cloudEnabled
                    onToggled: root.cloudEnabled = checked
                }
                Text {
                    text: "启用云平台接口"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }

            FormTextField {
                id: serverUrlField
                Layout.fillWidth: true
                label: "服务器地址"
                text: root.serverUrl
                placeholderText: "https://cloud.example.com"
            }
            Binding { target: root; property: "serverUrl"; value: serverUrlField.text }

            FormTextField {
                id: apiKeyField
                Layout.fillWidth: true
                label: "API密钥"
                text: root.apiKey
                placeholderText: "请输入API密钥"
            }
            Binding { target: root; property: "apiKey"; value: apiKeyField.text }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "方法库"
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
                    checked: root.methodSyncEnabled
                    onToggled: root.methodSyncEnabled = checked
                }
                Text {
                    text: "启用方法库同步"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
            Text {
                Layout.fillWidth: true
                text: "从云平台同步分析方法至本地"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "图谱库"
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
                    checked: root.spectrumLibSyncEnabled
                    onToggled: root.spectrumLibSyncEnabled = checked
                }
                Text {
                    text: "启用图谱库同步"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
            Text {
                Layout.fillWidth: true
                text: "从云平台同步标准图谱库至本地"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            FormComboBox {
                Layout.fillWidth: true
                label: "同步间隔 (小时)"
                model: ["1", "6", "12", "24", "48"]
                currentIndex: Math.max(0, ["1", "6", "12", "24", "48"].indexOf(root.syncInterval))
                textRole: ""
                onActivated: function(idx) {
                    root.syncInterval = ["1", "6", "12", "24", "48"][idx]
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
