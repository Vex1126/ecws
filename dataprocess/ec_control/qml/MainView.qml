import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ECControl 1.0

/**
 * 控制模块：用于复刻图片左侧“设备/实验技术/开始停止”等控制区。
 * 目前是 UI 骨架，后续可接入采集与设备控制逻辑。
 */
Item {
    id: root
    anchors.fill: parent

    // 暂时保持无后端依赖：这里只暴露信号供外部拼装调用
    signal startRequested()
    signal stopRequested()

    property bool running: false
    property var instrumentIds: ["EW500-1", "EW500-2", "EW600-1", "EW600-2", "EW800-1"]

    ModulePanel {
        anchors.fill: parent
        title: qsTr("控制")
        iconColor: "#2196F3"

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            // 左侧：设备列表
            ColumnLayout {
                Layout.preferredWidth: 220
                Layout.fillHeight: true
                spacing: 8

                Label {
                    text: qsTr("设备")
                    font.pixelSize: 12
                    font.bold: true
                    color: "#333"
                }

                ListView {
                    id: deviceList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.instrumentIds

                    delegate: Rectangle {
                        required property string modelData
                        width: deviceList.width
                        height: 26
                        radius: 3
                        color: ListView.isCurrentItem ? "#e3f2fd" : "#f5f5f5"
                        border.color: ListView.isCurrentItem ? "#2a7fd4" : "#ddd"
                        border.width: 1

                        MouseArea {
                            anchors.fill: parent
                            onClicked: deviceList.currentIndex = index
                        }

                        Label {
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 11
                            color: "#333"
                        }
                    }
                }
            }

            // 右侧：实验技术与运行按钮
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Label {
                    text: qsTr("实验技术")
                    font.pixelSize: 12
                    font.bold: true
                    color: "#333"
                }

                GridLayout {
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: [qsTr("1-CV"), qsTr("2-LCV"), qsTr("4-Tafel"), qsTr("5-CV"), qsTr("6-CV")]
                        delegate: Rectangle {
                            width: 120
                            height: 34
                            radius: 4
                            color: "#f5f5f5"
                            border.color: "#ddd"
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: 11
                                color: "#333"
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: techniquePicker.currentTechnique = modelData
                            }
                        }
                    }
                }

                QtObject {
                    id: techniquePicker
                    property string currentTechnique: qsTr("1-CV")
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#e0e0e0"
                }

                Label {
                    text: qsTr("当前技术：%1").arg(techniquePicker.currentTechnique)
                    font.pixelSize: 11
                    color: "#666"
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Button {
                        text: running ? qsTr("运行中…") : qsTr("开始")
                        enabled: !root.running
                        onClicked: {
                            root.running = true
                            root.startRequested()
                        }
                    }
                    Button {
                        text: qsTr("停止")
                        enabled: root.running
                        onClicked: {
                            root.running = false
                            root.stopRequested()
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Label {
                    text: qsTr("状态：") + (root.running ? qsTr("运行中") : qsTr("待机"))
                    font.pixelSize: 11
                    color: root.running ? "#2a7fd4" : "#888"
                }
            }
        }
    }
}

