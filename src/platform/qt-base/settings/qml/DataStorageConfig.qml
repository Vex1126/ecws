import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property string dataStoragePath: "D:\\MSData\\RawData"
    property string backupPath: "D:\\MSData\\Backup"
    property string namingTemplate: "自定义"
    property string fileExtension: ".raw"
    property string filePrefix: ""
    property string fileSuffix: ""
    property string dateFormat: "YYYYMMDD"
    property string timeFormat: "HHmmss"
    property string delimiter: ""
    property string autoSaveInterval: ""

    readonly property string _mod: "data_storage"

    function dataStoragePathWarnVisible() {
        try {
            if (typeof dataStoragePathCheck === "undefined" || !dataStoragePathCheck)
                return false
            return !dataStoragePathCheck.pathOk
        } catch (e) {
            return false
        }
    }
    function dataStoragePathWarnMessage() {
        try {
            if (typeof dataStoragePathCheck === "undefined" || !dataStoragePathCheck)
                return ""
            return dataStoragePathCheck.message || ""
        } catch (e) {
            return ""
        }
    }
    function dataStoragePathCheckRefreshSafe() {
        try {
            if (typeof dataStoragePathCheck !== "undefined" && dataStoragePathCheck)
                dataStoragePathCheck.refresh()
        } catch (e) {}
    }

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        dataStoragePath = s["data_storage.data_path"] || "D:\\MSData\\RawData"
        backupPath = s["data_storage.backup_path"] || "D:\\MSData\\Backup"
        namingTemplate = s["data_storage.naming_template"] || "自定义"
        fileExtension = s["data_storage.file_extension"] || ".raw"
        filePrefix = s["data_storage.file_prefix"] || ""
        fileSuffix = s["data_storage.file_suffix"] || ""
        dateFormat = s["data_storage.date_format"] || "YYYYMMDD"
        timeFormat = s["data_storage.time_format"] || "HHmmss"
        delimiter = s["data_storage.delimiter"] || ""
        autoSaveInterval = s["data_storage.auto_save_interval"] || ""
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("data_storage.data_path", dataStoragePath)
        databaseManager.setSetting("data_storage.backup_path", backupPath)
        databaseManager.setSetting("data_storage.naming_template", namingTemplate)
        databaseManager.setSetting("data_storage.file_extension", fileExtension)
        databaseManager.setSetting("data_storage.file_prefix", filePrefix)
        databaseManager.setSetting("data_storage.file_suffix", fileSuffix)
        databaseManager.setSetting("data_storage.date_format", dateFormat)
        databaseManager.setSetting("data_storage.time_format", timeFormat)
        databaseManager.setSetting("data_storage.delimiter", delimiter)
        databaseManager.setSetting("data_storage.auto_save_interval", autoSaveInterval)
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "数据存储配置"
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
            visible: root.dataStoragePathWarnVisible()
            color: "#FFEBEE"
            border.width: 1
            border.color: Theme.errorColor
            radius: Theme.radiusSmall
            Layout.preferredHeight: pathWarnCol.implicitHeight + Theme.spacingM * 2

            ColumnLayout {
                id: pathWarnCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spacingM
                spacing: Theme.spacingS
                Text {
                    text: qsTr("数据路径检查失败（将写入系统日志）")
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                    color: Theme.errorColor
                }
                Text {
                    text: root.dataStoragePathWarnMessage()
                    font.pixelSize: Theme.fontSizeCaption
                    color: Theme.textPrimary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            Text {
                Layout.fillWidth: true
                text: "存储路径"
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
                spacing: Theme.spacingM
                Text {
                    text: "默认数据存储路径"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                    Layout.preferredWidth: 140
                }
                FigmaTextField {
                    id: dataPathField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    text: root.dataStoragePath
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.inputTextColor
                    placeholderTextColor: Theme.inputPlaceholderTextColor
                    onTextChanged: root.dataStoragePath = text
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

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingM
                Text {
                    text: "备份路径"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textPrimary
                    Layout.preferredWidth: 140
                }
                FigmaTextField {
                    id: backupPathField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    text: root.backupPath
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.inputTextColor
                    placeholderTextColor: Theme.inputPlaceholderTextColor
                    onTextChanged: root.backupPath = text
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

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "文件命名规则"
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
                    label: "命名模板"
                    model: ["自定义", "日期时间", "序号"]
                    currentIndex: ["自定义", "日期时间", "序号"].indexOf(root.namingTemplate)
                    textRole: ""
                    onActivated: function(idx) {
                        root.namingTemplate = ["自定义", "日期时间", "序号"][idx]
                    }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "文件扩展名"
                    model: [".raw", ".dat", ".csv", ".txt"]
                    currentIndex: Math.max(0, [".raw", ".dat", ".csv", ".txt"].indexOf(root.fileExtension))
                    textRole: ""
                    onActivated: function(idx) {
                        root.fileExtension = [".raw", ".dat", ".csv", ".txt"][idx]
                    }
                }
                FormTextField {
                    id: prefixField
                    Layout.fillWidth: true
                    label: "文件前缀"
                    text: root.filePrefix
                    placeholderText: "可选前缀"
                }
                Binding { target: root; property: "filePrefix"; value: prefixField.text }
                FormTextField {
                    id: suffixField
                    Layout.fillWidth: true
                    label: "文件后缀"
                    text: root.fileSuffix
                    placeholderText: "可选后缀"
                }
                Binding { target: root; property: "fileSuffix"; value: suffixField.text }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "日期格式"
                    model: ["YYYYMMDD", "YYYY-MM-DD", "DD/MM/YYYY"]
                    currentIndex: Math.max(0, ["YYYYMMDD", "YYYY-MM-DD", "DD/MM/YYYY"].indexOf(root.dateFormat))
                    textRole: ""
                    onActivated: function(idx) {
                        root.dateFormat = ["YYYYMMDD", "YYYY-MM-DD", "DD/MM/YYYY"][idx]
                    }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "时间格式"
                    model: ["HHmmss", "HH:mm:ss", "HH-mm-ss"]
                    currentIndex: Math.max(0, ["HHmmss", "HH:mm:ss", "HH-mm-ss"].indexOf(root.timeFormat))
                    textRole: ""
                    onActivated: function(idx) {
                        root.timeFormat = ["HHmmss", "HH:mm:ss", "HH-mm-ss"][idx]
                    }
                }
                FormTextField {
                    id: delimiterField
                    Layout.fillWidth: true
                    label: "分隔符"
                    text: root.delimiter
                }
                Binding { target: root; property: "delimiter"; value: delimiterField.text }
                FormTextField {
                    id: autoSaveField
                    Layout.fillWidth: true
                    label: "自动保存间隔 (分钟)"
                    text: root.autoSaveInterval
                }
                Binding { target: root; property: "autoSaveInterval"; value: autoSaveField.text }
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
                    if (saveToDb()) {
                        loadFromDb()
                        root.dataStoragePathCheckRefreshSafe()
                        if (typeof hostSession !== "undefined" && hostSession)
                            hostSession.refreshDataStorageFromDb()
                    }
                }
            }
        }
    }
}
