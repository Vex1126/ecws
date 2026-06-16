import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.GlobalSetting 1.0

Item {
    id: root

    property var host
    property alias gridColumns: settingsGrid.columns

    width: parent ? parent.width : implicitWidth
    height: settingsGrid.implicitHeight

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: if (host) timeLabel.text = host.formatCurrentTime()
    }

    GridLayout {
        id: settingsGrid
        width: parent.width
        columns: width >= 1024 ? 2 : 1
        columnSpacing: 24
        rowSpacing: 24

        GsSectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            iconName: "zap"
            title: qsTr("工频设置")
            subtitle: "Line Frequency"

            ColumnLayout {
                width: parent.width
                spacing: 12

                GsInfoTip {
                    Layout.fillWidth: true
                    text: qsTr("工频设置影响交流阻抗测量和滤波算法，需与当地电网频率一致")
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 12

                    GsOptionTile {
                        Layout.fillWidth: true
                        title: "50 Hz"
                        subtitle: qsTr("中国大陆、欧洲等")
                        thickBorder: true
                        titleSize: 20
                        selected: host.lineFrequency === "50Hz"
                        onClicked: {
                            host.lineFrequency = "50Hz"
                            host.markDirty()
                        }
                    }

                    GsOptionTile {
                        Layout.fillWidth: true
                        title: "60 Hz"
                        subtitle: qsTr("美国、日本等")
                        thickBorder: true
                        titleSize: 20
                        selected: host.lineFrequency === "60Hz"
                        onClicked: {
                            host.lineFrequency = "60Hz"
                            host.markDirty()
                        }
                    }
                }
            }
        }

        GsSectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            iconName: "lineChart"
            title: qsTr("坐标轴方向")
            subtitle: "Axis Direction"

            ColumnLayout {
                width: parent.width
                spacing: 12

                GsInfoTip {
                    Layout.fillWidth: true
                    text: qsTr("决定图谱电位和电流增大方向")
                }

                Label { text: qsTr("电位轴"); font.pixelSize: 14; color: GsDialogTheme.fgColor }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 12

                    GsOptionTile {
                        Layout.fillWidth: true
                        title: qsTr("向左正")
                        selected: host.axisDirection.voltage === "positive-left"
                        onClicked: {
                            host.axisDirection = { voltage: "positive-left", current: host.axisDirection.current }
                            host.markDirty()
                        }
                    }

                    GsOptionTile {
                        Layout.fillWidth: true
                        title: qsTr("向右正")
                        selected: host.axisDirection.voltage === "positive-right"
                        onClicked: {
                            host.axisDirection = { voltage: "positive-right", current: host.axisDirection.current }
                            host.markDirty()
                        }
                    }
                }

                Label { text: qsTr("电流轴"); font.pixelSize: 14; color: GsDialogTheme.fgColor }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 12

                    GsOptionTile {
                        Layout.fillWidth: true
                        title: qsTr("向上正")
                        selected: host.axisDirection.current === "positive-up"
                        onClicked: {
                            host.axisDirection = { voltage: host.axisDirection.voltage, current: "positive-up" }
                            host.markDirty()
                        }
                    }

                    GsOptionTile {
                        Layout.fillWidth: true
                        title: qsTr("向下正")
                        selected: host.axisDirection.current === "positive-down"
                        onClicked: {
                            host.axisDirection = { voltage: host.axisDirection.voltage, current: "positive-down" }
                            host.markDirty()
                        }
                    }
                }
            }
        }

        GsSectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            iconName: "activity"
            title: qsTr("电流极性")
            subtitle: "Current Polarity"

            ColumnLayout {
                width: parent.width
                spacing: 12

                GsInfoTip {
                    Layout.fillWidth: true
                    text: qsTr("定义阳极电流和阴极电流的正负符号约定")
                }

                GsOptionTile {
                    Layout.fillWidth: true
                    title: qsTr("阳极电流为正 (IUPAC 标准)")
                    subtitle: qsTr("氧化反应电流为正值，还原反应电流为负值")
                    thickBorder: true
                    titleSize: 15
                    selected: host.currentPolarity === "anodic-positive"
                    onClicked: {
                        host.currentPolarity = "anodic-positive"
                        host.markDirty()
                    }
                }

                GsOptionTile {
                    Layout.fillWidth: true
                    title: qsTr("阴极电流为正 (传统约定)")
                    subtitle: qsTr("还原反应电流为正值，氧化反应电流为负值")
                    thickBorder: true
                    titleSize: 15
                    selected: host.currentPolarity === "cathodic-positive"
                    onClicked: {
                        host.currentPolarity = "cathodic-positive"
                        host.markDirty()
                    }
                }
            }
        }

        GsSectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            iconName: "database"
            title: qsTr("数据长度")
            subtitle: "Data Length"

            ColumnLayout {
                width: parent.width
                spacing: 12

                GsInfoTip {
                    Layout.fillWidth: true
                    text: qsTr("决定每组数据的最大长度，每当数据超过允许的最大点数时，数据存储间隔会自动加倍。")
                }

                Label { text: qsTr("数据长度"); font.pixelSize: 14; color: GsDialogTheme.fgColor }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 12

                    Repeater {
                        model: host.dataLengthOptions

                        GsOptionTile {
                            Layout.fillWidth: true
                            title: modelData + "K"
                            selected: host.dataLength === modelData
                            onClicked: {
                                host.dataLength = modelData
                                host.markDirty()
                            }
                        }
                    }
                }
            }
        }

        GsSectionCard {
            Layout.fillWidth: true
            Layout.columnSpan: settingsGrid.columns
            iconName: "clock"
            title: qsTr("时间同步")
            subtitle: "Time Synchronization"

            ColumnLayout {
                width: parent.width
                spacing: 16

                GsInfoTip {
                    Layout.fillWidth: true
                    text: qsTr("决定设备与电脑时间同步的方式")
                }

                RowLayout {
                    spacing: 12

                    CheckBox {
                        id: timeSyncCheck
                        checked: host.timeSync.enabled
                        onToggled: {
                            host.timeSync = { enabled: checked }
                            host.markDirty()
                        }

                        indicator: Rectangle {
                            implicitWidth: 16
                            implicitHeight: 16
                            radius: 4
                            border.width: 1
                            border.color: GsDialogTheme.borderColor
                            color: timeSyncCheck.checked ? GsDialogTheme.primaryColor : GsDialogTheme.dialogBg

                            SVG {
                                anchors.centerIn: parent
                                visible: timeSyncCheck.checked
                                width: 12
                                height: 12
                                iconName: "check"
                                iconColor: "#FFFFFF"
                                strokeWidth: 2
                            }
                        }
                    }

                    Label {
                        text: qsTr("设备连接时，自动启动时间同步")
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: GsDialogTheme.fgColor
                    }
                }

                ColumnLayout {
                    Layout.maximumWidth: 448
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: timeBoxColumn.implicitHeight + 32
                        radius: GsDialogTheme.dialogRadius
                        color: GsDialogTheme.sectionBg
                        border.width: 1
                        border.color: GsDialogTheme.borderColor

                        ColumnLayout {
                            id: timeBoxColumn
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 8

                            Label {
                                text: qsTr("当前系统时间")
                                font.pixelSize: 12
                                color: GsDialogTheme.mutedColor
                            }

                            Label {
                                id: timeLabel
                                text: host.formatCurrentTime()
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                font.family: "Consolas, Courier New, monospace"
                                color: GsDialogTheme.fgColor
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: GsDialogTheme.dialogRadius
                        color: syncMouse.containsMouse ? GsDialogTheme.primaryHover : GsDialogTheme.primaryColor

                        Row {
                            anchors.centerIn: parent
                            spacing: 8

                            SVG {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                iconName: "clock"
                                iconColor: "#FFFFFF"
                                strokeWidth: GsDialogTheme.iconStrokeWidth
                            }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("手动同步到设备")
                                font.pixelSize: 14
                                color: "#FFFFFF"
                            }
                        }

                        MouseArea {
                            id: syncMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: host.handleTimeSyncNow()
                        }
                    }
                }
            }
        }
    }
}
