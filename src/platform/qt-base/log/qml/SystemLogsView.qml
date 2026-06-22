import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: root
    color: Theme.backgroundColor

    LogViewerModel {
        id: logModel
        logDirectory: (typeof databaseManager !== "undefined" && databaseManager)
            ? databaseManager.resolvedLogDirectoryPath
            : ""
        pollIntervalMs: 3000
        watchEnabled: true
        pageSize: 20
        filterLevel: "ALL"
        filterModule: ""
        searchText: ""
        filterUser: ""
        /* 默认日期见 LogViewerModel：当天 yyyy-MM-dd；留空起止=载入全部历史 */

        onLoadError: function (msg) {
            console.warn("LogViewer:", msg)
        }
    }

    function levelLabel(en) {
        var e = (en || "").toString().toUpperCase()
        if (e === "FATAL")
            return "致命"
        if (e === "ERROR")
            return "错误"
        if (e === "WARN")
            return "警告"
        if (e === "INFO")
            return "信息"
        if (e === "DEBUG")
            return "调试"
        if (e === "TRACE")
            return "跟踪"
        return en
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingXL
        spacing: Theme.spacingM

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM

            ColumnLayout {
                spacing: 4
                Layout.fillWidth: true

                Text {
                    text: "系统日志"
                    font.pixelSize: Theme.fontSizeH2
                    font.bold: true
                    color: Theme.textPrimary
                }
                Text {
                    text: "实时监控系统运行状态和操作记录（qt-log 落盘目录，支持监视与增量 tail）"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                spacing: Theme.spacingS

                FigmaButton {
                    text: "刷新"
                    flat: true
                    onClicked: logModel.refresh()
                }
                FigmaButton {
                    text: "导出日志"
                    flat: true
                    enabled: logModel.totalFilteredCount > 0
                    onClicked: exportLogDialog.open()
                }
                FigmaButton {
                    text: "清除日志"
                    flat: true
                    enabled: false
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM

            Repeater {
                model: [
                    { label: "总计", value: logModel.totalFilteredCount, bg: Theme.logStatTotalBg, icon: "file" },
                    { label: "错误", value: logModel.countFatalError, bg: Theme.logStatErrorBg, icon: "close" },
                    { label: "信息", value: logModel.countInfo, bg: Theme.logStatInfoBg, icon: "info" },
                    { label: "警告", value: logModel.countWarn, bg: Theme.logStatWarnBg, icon: "monitor" },
                    { label: "调试", value: logModel.countDebugTrace, bg: Theme.logStatSuccessBg, icon: "shield" }
                ]

                delegate: Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 96
                    radius: Theme.radiusMedium
                    color: modelData.bg
                    border.width: 1
                    border.color: Theme.borderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingM

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                text: modelData.label
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textSecondary
                            }
                            Text {
                                text: modelData.value
                                font.pixelSize: Theme.fontSizeH2
                                font.bold: true
                                color: Theme.textPrimary
                            }
                        }

                        Item {
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 48
                            Layout.alignment: Qt.AlignVCenter
                            opacity: 0.35
                            SVG {
                                anchors.centerIn: parent
                                width: 40
                                height: 40
                                iconName: modelData.icon
                                iconColor: Theme.textSecondary
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS

            FigmaTextField {
                id: searchField
                Layout.preferredWidth: Math.floor(root.width * 0.45)
                Layout.fillWidth: true
                placeholderText: "搜索消息或模块..."
                selectByMouse: true
                onEditingFinished: logModel.searchText = text
            }

            FigmaTextField {
                id: moduleFilterField
                Layout.preferredWidth: 140
                placeholderText: "模块筛选"
                selectByMouse: true
                onEditingFinished: logModel.filterModule = text.trim()
            }
            FigmaTextField {
                id: userFilterField
                Layout.preferredWidth: 120
                placeholderText: "用户筛选"
                selectByMouse: true
                onEditingFinished: logModel.filterUser = text.trim()
            }

            FigmaComboBox {
                id: levelCombo
                Layout.preferredWidth: 120
                model: ["全部级别", "致命", "错误", "警告", "信息", "调试", "跟踪"]
                Component.onCompleted: {
                    logModel.filterLevel = "ALL"
                }
                onActivated: function (i) {
                    var v = ["ALL", "FATAL", "ERROR", "WARN", "INFO", "DEBUG", "TRACE"][i]
                    logModel.filterLevel = v
                }
            }

            FigmaTextField {
                id: dateStartField
                Layout.preferredWidth: 120
                placeholderText: "开始 yyyy-MM-dd（空=不限）"
                font.pixelSize: Theme.fontSizeSmall
                onEditingFinished: logModel.filterDateStart = text.trim()
            }
            Label {
                text: "—"
                color: Theme.textSecondary
            }
            FigmaTextField {
                id: dateEndField
                Layout.preferredWidth: 120
                placeholderText: "结束 yyyy-MM-dd（空=不限）"
                font.pixelSize: Theme.fontSizeSmall
                onEditingFinished: logModel.filterDateEnd = text.trim()
            }
        }

        ListView {
            id: logList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.spacingS
            model: logModel

            delegate: Rectangle {
                width: logList.width
                height: entryColumn.implicitHeight + Theme.spacingL * 2
                radius: Theme.radiusSmall
                color: Theme.surfaceColor
                border.width: 1
                border.color: Theme.logEntryBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingM

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        Layout.alignment: Qt.AlignTop
                        radius: 20
                        color: {
                            var k = model.levelKey
                            if (k === "error")
                                return "#FFEBEE"
                            if (k === "warn")
                                return "#FFF8E1"
                            if (k === "debug")
                                return "#F3E5F5"
                            return "#E3F2FD"
                        }

                        Text {
                            anchors.centerIn: parent
                            text: model.levelKey === "error" ? "!" : (model.levelKey === "warn" ? "!" : "i")
                            font.bold: true
                            font.pixelSize: 18
                            color: Theme.textPrimary
                        }
                    }

                    ColumnLayout {
                        id: entryColumn
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingS

                            Text {
                                text: model.timestampDisplay
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textSecondary
                            }

                            Rectangle {
                                height: 22
                                width: levelLabel.width + 12
                                radius: 4
                                color: {
                                    var k = model.levelKey
                                    if (k === "error")
                                        return "#FFCDD2"
                                    if (k === "warn")
                                        return "#FFE082"
                                    if (k === "debug")
                                        return "#E1BEE7"
                                    return "#BBDEFB"
                                }
                                Text {
                                    id: levelLabel
                                    anchors.centerIn: parent
                                    text: root.levelLabel(model.level)
                                    font.pixelSize: Theme.fontSizeCaption
                                    color: Theme.textPrimary
                                }
                            }

                            Rectangle {
                                height: 22
                                width: catLabel.width + 12
                                radius: 4
                                color: Theme.logBadgeCategoryBg
                                Text {
                                    id: catLabel
                                    anchors.centerIn: parent
                                    text: "系统"
                                    font.pixelSize: Theme.fontSizeCaption
                                    color: Theme.textPrimary
                                }
                            }

                            Rectangle {
                                height: 22
                                width: modLabel.width + 12
                                radius: 4
                                color: Theme.logBadgeModuleBg
                                Text {
                                    id: modLabel
                                    anchors.centerIn: parent
                                    text: model.module
                                    font.pixelSize: Theme.fontSizeCaption
                                    color: Theme.textPrimary
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: "操作人: " + model.userId
                                font.pixelSize: Theme.fontSizeCaption
                                color: Theme.textSecondary
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: model.message
                            font.pixelSize: Theme.fontSizeBody
                            color: Theme.textPrimary
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM

            Text {
                text: "共 " + logModel.totalFilteredCount + " 条 · 第 " + (logModel.pageIndex + 1) + " / " + Math.max(1, logModel.pageCount) + " 页"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }

            Item { Layout.fillWidth: true }

            RowLayout {
                spacing: 4
                FigmaButton {
                    text: "上一页"
                    flat: true
                    enabled: logModel.pageIndex > 0
                    onClicked: logModel.pageIndex = logModel.pageIndex - 1
                }
                FigmaButton {
                    text: "下一页"
                    flat: true
                    enabled: logModel.pageIndex < logModel.pageCount - 1
                    onClicked: logModel.pageIndex = logModel.pageIndex + 1
                }
            }
        }
    }

    FileDialog {
        id: exportLogDialog
        title: "导出日志"
        fileMode: FileDialog.SaveFile
        defaultSuffix: "tsv"
        nameFilters: [ "Tab 文本 (*.tsv)", "所有文件 (*)" ]
        onAccepted: {
            var path = exportLogDialog.selectedFile.toString()
            if (path.indexOf("file:///") === 0) {
                path = path.replace(/^(file:\/\/\/)/, "")
                if (Qt.platform.os === "windows" && path.length > 0 && path.charAt(0) === "/")
                    path = path.substring(1)
            }
            logModel.exportFilteredToFile(path)
        }
    }

    Component.onCompleted: {
        dateStartField.text = logModel.filterDateStart
        dateEndField.text = logModel.filterDateEnd
        logModel.filterModule = moduleFilterField.text.trim()
        logModel.searchText = searchField.text
        logModel.filterUser = userFilterField.text.trim()
        logModel.refresh()
    }
}
