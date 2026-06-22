import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property string logLevel: "INFO"
    property string logPath: "D:\\MSData\\Logs"
    property string maxFileSize: "100"
    property string retentionDays: "30"
    property bool systemLogEnabled: true
    property bool userOpLogEnabled: true
    property bool errorLogEnabled: true
    property bool showRealtimeLog: false

    readonly property string _mod: "log"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        logLevel = s["log.log_level"] || "INFO"
        logPath = s["log.log_path"] || "D:\\MSData\\Logs"
        maxFileSize = s["log.max_file_size"] || "100"
        retentionDays = s["log.retention_days"] || "30"
        systemLogEnabled = (s["log.system_log"] || "1") === "1"
        userOpLogEnabled = (s["log.user_op_log"] || "1") === "1"
        errorLogEnabled = (s["log.error_log"] || "1") === "1"
        showRealtimeLog = (s["log.show_realtime"] || "0") === "1"
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("log.log_level", logLevel)
        databaseManager.setSetting("log.log_path", logPath)
        databaseManager.setSetting("log.max_file_size", maxFileSize)
        databaseManager.setSetting("log.retention_days", retentionDays)
        databaseManager.setSetting("log.system_log", systemLogEnabled ? "1" : "0")
        databaseManager.setSetting("log.user_op_log", userOpLogEnabled ? "1" : "0")
        databaseManager.setSetting("log.error_log", errorLogEnabled ? "1" : "0")
        databaseManager.setSetting("log.show_realtime", showRealtimeLog ? "1" : "0")
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "日志设置"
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
                text: "日志配置"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spacingL
                rowSpacing: Theme.spacingM

                FormComboBox {
                    Layout.fillWidth: true
                    label: "日志级别"
                    model: ["DEBUG", "INFO", "WARNING", "ERROR"]
                    currentIndex: Math.max(0, ["DEBUG", "INFO", "WARNING", "ERROR"].indexOf(root.logLevel))
                    textRole: ""
                    onActivated: function(idx) {
                        root.logLevel = ["DEBUG", "INFO", "WARNING", "ERROR"][idx]
                    }
                }
                FormTextField {
                    id: maxSizeField
                    Layout.fillWidth: true
                    label: "单文件最大值 (MB)"
                    text: root.maxFileSize
                    hint: "单位:MB,范围10-100,达到上限后自动滚动新建日志"
                }
                Binding { target: root; property: "maxFileSize"; value: maxSizeField.text }
                FormTextField {
                    id: retentionField
                    Layout.fillWidth: true
                    label: "保留天数"
                    text: root.retentionDays
                    hint: "范围7-90天,超过保留期的日志将自动删除"
                }
                Binding { target: root; property: "retentionDays"; value: retentionField.text }
                RowLayout {
                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                    spacing: Theme.spacingM
                    Text {
                        text: "日志路径"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textPrimary
                        Layout.preferredWidth: 140
                    }
                    FigmaTextField {
                        id: logPathField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        text: root.logPath
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.inputTextColor
                        placeholderTextColor: Theme.inputPlaceholderTextColor
                        onTextChanged: root.logPath = text
                        background: Rectangle {
                            color: Theme.surfaceColor
                            border.color: "#c0c0c0"
                            border.width: 1
                            radius: Theme.radiusSmall
                        }
                    }
                    FigmaButton {
                        text: "浏览..."
                        Layout.preferredWidth: 80
                        onClicked: { }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                text: "级别越高,记录的日志越详细"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "日志类型"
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
                    checked: root.systemLogEnabled
                    onToggled: root.systemLogEnabled = checked
                }
                Text {
                    text: "系统运行日志"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.preferredWidth: 8 }
                FigmaCheckBox {
                    implicitWidth: 8
                    implicitHeight: 8
                    checked: root.userOpLogEnabled
                    onToggled: root.userOpLogEnabled = checked
                }
                Text {
                    text: "用户操作日志"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.preferredWidth: 8 }
                FigmaCheckBox {
                    implicitWidth: 8
                    implicitHeight: 8
                    checked: root.errorLogEnabled
                    onToggled: root.errorLogEnabled = checked
                }
                Text {
                    text: "错误异常日志"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "显示选项"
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
                    checked: root.showRealtimeLog
                    onToggled: root.showRealtimeLog = checked
                }
                Text {
                    text: "在主界面显示实时日志窗口"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                }
            }
            Text {
                Layout.fillWidth: true
                text: "启用后将在主界面底部显示实时日志输出窗口"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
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
