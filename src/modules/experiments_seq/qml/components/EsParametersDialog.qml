import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

Popup {
    id: root
    signal saved(var parameters)

    property string sequenceName: ""
    property var parameters: ({})

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color sectionBg: "#33F5F5F5"
    readonly property color primaryColor: Theme.inesaPrimaryBlue
    readonly property color accentColor: "#36CFC9"
    readonly property color accentTint: "#1A36CFC9"
    readonly property color accentBorder: "#4D36CFC9"

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(896, (parent ? parent.width : 896) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    readonly property int maxBodyHeight: parent ? Math.round(parent.height * 0.85) - 122 : 640

    function patchParameters(patch) {
        parameters = Object.assign({}, parameters, patch)
    }

    onOpened: {
        parameters = Object.assign({}, ExperimentSequenceStore.defaultParameters(), parameters)
    }

    Overlay.modal: Rectangle { color: "#59000000" }
    background: Rectangle { radius: 8; color: "#FFFFFF"; border.width: 1; border.color: root.borderColor }

    component CompactRadio: RadioButton {
        id: control
        readonly property real outerSize: 14
        readonly property real innerSize: 8

        Layout.preferredWidth: outerSize
        Layout.preferredHeight: outerSize
        Layout.alignment: Qt.AlignVCenter
        spacing: 0
        padding: 0

        indicator: Item {
            implicitWidth: control.outerSize
            implicitHeight: control.outerSize
            x: control.leftPadding + (control.availableWidth - width) / 2
            y: control.topPadding + (control.availableHeight - height) / 2

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 1.5
                border.color: control.checked ? root.primaryColor : root.borderColor
            }
            Rectangle {
                anchors.centerIn: parent
                width: control.innerSize
                height: control.innerSize
                radius: width / 2
                color: root.primaryColor
                visible: control.checked
            }
        }

        contentItem: Item { implicitWidth: 0; implicitHeight: 0 }
    }

    component CompactCheckBox: CheckBox {
        id: control
        readonly property real boxSize: 14

        Layout.preferredWidth: boxSize
        Layout.preferredHeight: boxSize
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
        spacing: 0
        padding: 0

        indicator: Item {
            implicitWidth: control.boxSize
            implicitHeight: control.boxSize
            x: control.leftPadding + (control.availableWidth - width) / 2
            y: control.topPadding + (control.availableHeight - height) / 2

            Rectangle {
                anchors.fill: parent
                radius: 3
                color: control.checked ? root.primaryColor : "#FFFFFF"
                border.width: 1.5
                border.color: control.checked ? root.primaryColor : root.borderColor
            }
            Label {
                anchors.centerIn: parent
                text: "\u2713"
                font.pixelSize: 10
                font.weight: Font.Bold
                color: "#FFFFFF"
                visible: control.checked
            }
        }

        contentItem: Item { implicitWidth: 0; implicitHeight: 0 }
    }

    component InnerCard: Rectangle {
        default property alias content: innerCol.data
        Layout.fillWidth: true
        implicitHeight: innerCol.implicitHeight + 32
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: root.borderColor

        ColumnLayout {
            id: innerCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 12
        }
    }

    component SectionBlock: Rectangle {
        id: sectionBlock
        property string title: ""
        property string iconName: "settings"
        default property alias content: sectionCol.data

        Layout.fillWidth: true
        implicitHeight: sectionCol.implicitHeight + 40
        radius: 8
        color: root.sectionBg
        border.width: 1
        border.color: root.borderColor

        ColumnLayout {
            id: sectionCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 20
            spacing: 16

            RowLayout {
                spacing: 8
                SVG { width: 20; height: 20; iconName: sectionBlock.iconName; iconColor: root.primaryColor }
                Label {
                    text: sectionBlock.title
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: root.fgColor
                }
            }
        }
    }

    contentItem: ColumnLayout {
        spacing: 0

        // 头部
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 16

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: closeBtn.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    text: qsTr("序列参数设置")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: root.fgColor
                }
                Label {
                    Layout.fillWidth: true
                    text: root.sequenceName
                    font.pixelSize: 14
                    color: root.mutedColor
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: closeBtn
                anchors.right: parent.right
                anchors.top: parent.top
                width: 32
                height: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"

                SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "close"
                    iconColor: root.mutedColor
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(formCol.implicitHeight + 48, root.maxBodyHeight)
            clip: true
            contentWidth: width
            contentHeight: formCol.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: formCol
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 24

                // 电解池特性参数
                SectionBlock {
                    title: qsTr("电解池特性参数")
                    iconName: "flaskConical"

                    InnerCard {
                        Label {
                            text: qsTr("体系")
                            font.pixelSize: 13
                            color: "#991D2129"
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 32
                            RowLayout {
                                spacing: 8
                                CompactRadio {
                                    checked: parameters.electrodeSystem === "3-electrode"
                                    onClicked: root.patchParameters({ electrodeSystem: "3-electrode" })
                                }
                                Label {
                                    text: qsTr("三电极体系")
                                    font.pixelSize: 14
                                    color: root.fgColor
                                }
                            }
                            RowLayout {
                                spacing: 8
                                CompactRadio {
                                    checked: parameters.electrodeSystem === "4-electrode"
                                    onClicked: root.patchParameters({ electrodeSystem: "4-electrode" })
                                }
                                Label {
                                    text: qsTr("四电极体系")
                                    font.pixelSize: 14
                                    color: root.fgColor
                                }
                            }
                        }
                        Label {
                            visible: parameters.electrodeSystem === "4-electrode"
                            Layout.fillWidth: true
                            text: qsTr("勾选四电极体系可将恒电位器设置为4电极模式。第4个电极用于感应由于电极夹、连接器、继电器和电路板轨迹的接触电阻而引起的电压降，可消除接触电阻的影响，使低阻抗电池测量成为可能。")
                            font.pixelSize: 12
                            color: root.mutedColor
                            wrapMode: Text.WordWrap
                        }
                    }

                    InnerCard {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            CompactCheckBox {
                                checked: parameters.useInternalCircuit === true
                                onToggled: root.patchParameters({ useInternalCircuit: checked })
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label {
                                    text: qsTr("使用内部模拟电路进行测试")
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    color: root.fgColor
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: qsTr("选中此框，用仪器内部虚拟电池（内置1kΩ电阻）代替外部电池运行实验，对测试仪器很有用")
                                    font.pixelSize: 12
                                    color: root.mutedColor
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                }

                // 高级参数设置
                SectionBlock {
                    title: qsTr("高级参数设置")
                    iconName: "settings"

                    InnerCard {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            CompactCheckBox {
                                checked: parameters.dataSmoothing === true
                                onToggled: root.patchParameters({ dataSmoothing: checked })
                            }
                            Label {
                                Layout.fillWidth: true
                                text: qsTr("启用数据平滑")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: root.fgColor
                            }
                        }
                        ColumnLayout {
                            visible: parameters.dataSmoothing === true
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: qsTr("平滑点数"); font.pixelSize: 14; color: root.fgColor }
                            ComboBox {
                                Layout.fillWidth: true
                                model: [
                                    { t: qsTr("3 点平滑"), v: 3 },
                                    { t: qsTr("5 点平滑"), v: 5 },
                                    { t: qsTr("7 点平滑"), v: 7 },
                                    { t: qsTr("9 点平滑"), v: 9 }
                                ]
                                textRole: "t"
                                valueRole: "v"
                                currentIndex: Math.max(0, [3, 5, 7, 9].indexOf(parameters.smoothingPoints || 5))
                                onActivated: root.patchParameters({ smoothingPoints: currentValue })
                            }
                        }
                    }

                    InnerCard {
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            CompactCheckBox {
                                checked: parameters.autoSave !== false
                                onToggled: root.patchParameters({ autoSave: checked })
                            }
                            Label {
                                Layout.fillWidth: true
                                text: qsTr("启用自动保存")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: root.fgColor
                            }
                        }
                        ColumnLayout {
                            visible: parameters.autoSave !== false
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: qsTr("保存间隔 (秒)"); font.pixelSize: 14; color: root.fgColor }
                            ComboBox {
                                Layout.fillWidth: true
                                model: [
                                    { t: qsTr("60 秒"), v: 60 },
                                    { t: qsTr("120 秒"), v: 120 },
                                    { t: qsTr("300 秒 (5 分钟)"), v: 300 },
                                    { t: qsTr("600 秒 (10 分钟)"), v: 600 }
                                ]
                                textRole: "t"
                                valueRole: "v"
                                currentIndex: Math.max(0, [60, 120, 300, 600].indexOf(parameters.saveInterval || 300))
                                onActivated: root.patchParameters({ saveInterval: currentValue })
                            }
                        }
                    }

                    InnerCard {
                        Label { text: qsTr("数据存储格式"); font.pixelSize: 14; color: root.fgColor }
                        ComboBox {
                            Layout.fillWidth: true
                            model: [
                                { t: qsTr("二进制格式 (.bin)"), v: "bin" },
                                { t: qsTr("文本格式 (.txt)"), v: "txt" },
                                { t: qsTr("CSV 格式 (.csv)"), v: "csv" },
                                { t: qsTr("HDF5 格式 (.hdf5)"), v: "hdf5" }
                            ]
                            textRole: "t"
                            valueRole: "v"
                            currentIndex: Math.max(0, ["bin", "txt", "csv", "hdf5"].indexOf(parameters.dataFormat || "bin"))
                            onActivated: root.patchParameters({ dataFormat: currentValue })
                        }
                    }
                }

                // 提示信息
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: tipRow.implicitHeight + 24
                    radius: 8
                    color: root.accentTint
                    border.width: 1
                    border.color: root.accentBorder

                    RowLayout {
                        id: tipRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        SVG {
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 2
                            width: 16
                            height: 16
                            iconName: "info"
                            iconColor: root.accentColor
                            strokeWidth: 1.5
                        }
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("序列参数设置将应用于该序列中的所有实验方法，锁定后不可修改")
                            font.pixelSize: 12
                            color: root.accentColor
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            spacing: 12
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: root.borderColor
                Label { anchors.centerIn: parent; text: qsTr("取消"); font.pixelSize: 14; color: root.fgColor }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
            }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: okMouse.containsMouse ? "#1A5A93" : root.primaryColor
                Label { anchors.centerIn: parent; text: qsTr("保存"); font.pixelSize: 14; color: "#FFFFFF" }
                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.saved(parameters)
                        root.close()
                    }
                }
            }
        }
    }
}
