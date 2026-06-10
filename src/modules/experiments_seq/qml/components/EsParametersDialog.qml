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
    property bool _syncingForm: false

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(900, (parent ? parent.width : 900) - 40)
    height: Math.min(720, (parent ? parent.height : 720) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    onOpened: dialogRoot.syncForm()

    Overlay.modal: Rectangle { color: "#59000000" }
    background: Rectangle { radius: 8; color: "#FFFFFF"; border.width: 1; border.color: "#E8E8E8" }

    contentItem: ColumnLayout {
        id: dialogRoot
        spacing: 0

        function syncForm() {
            root._syncingForm = true
            electrodeAreaSpin.value = Math.round((root.parameters.electrodeArea || 1.0) * 10)
            cellVolumeSpin.value = root.parameters.cellVolume || 50
            compensationLevelSpin.value = root.parameters.compensationLevel || 85
            root._syncingForm = false
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Label { text: qsTr("序列参数设置"); font.pixelSize: 18; font.weight: Font.Medium; color: "#1D2129" }
                Label { text: root.sequenceName; font.pixelSize: 14; color: "#86909C" }
            }
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"
                SVG { anchors.centerIn: parent; width: 20; height: 20; iconName: "close"; iconColor: "#86909C" }
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: formCol.implicitHeight
            ColumnLayout {
                id: formCol
                width: parent.width
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 24
                spacing: 24

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: cellSection.implicitHeight + 40
                    radius: 8
                    color: "#33F5F5F5"
                    border.width: 1
                    border.color: "#E8E8E8"
                    ColumnLayout {
                        id: cellSection
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 16
                        RowLayout {
                            spacing: 8
                            SVG { width: 20; height: 20; iconName: "flaskConical"; iconColor: Theme.inesaPrimaryBlue }
                            Label { text: qsTr("电解池特性参数"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 16
                            rowSpacing: 16
                            Label { text: qsTr("电解池类型"); font.pixelSize: 14; color: "#1D2129" }
                            ComboBox {
                                Layout.fillWidth: true
                                model: [
                                    { t: qsTr("标准电解池"), v: "standard" },
                                    { t: qsTr("微型电解池"), v: "micro" },
                                    { t: qsTr("流动电解池"), v: "flow" },
                                    { t: qsTr("自定义电解池"), v: "custom" }
                                ]
                                textRole: "t"
                                valueRole: "v"
                                currentIndex: ["standard","micro","flow","custom"].indexOf(parameters.cellType || "standard")
                                onActivated: parameters = Object.assign({}, parameters, { cellType: currentValue })
                            }
                            Label { text: qsTr("参比电极类型"); font.pixelSize: 14; color: "#1D2129" }
                            ComboBox {
                                Layout.fillWidth: true
                                model: ["SCE", "Ag/AgCl", "SHE", "Hg/HgO", "Custom"]
                                currentIndex: Math.max(0, model.indexOf(parameters.referenceElectrode || "SCE"))
                                onActivated: parameters = Object.assign({}, parameters, { referenceElectrode: currentText })
                            }
                            Label { text: qsTr("电极面积 (cm²)"); font.pixelSize: 14; color: "#1D2129" }
                            SpinBox {
                                id: electrodeAreaSpin
                                Layout.fillWidth: true
                                from: 1
                                to: 100000
                                stepSize: 1
                                onValueChanged: {
                                    if (root._syncingForm)
                                        return
                                    root.parameters = Object.assign({}, root.parameters,
                                                                 { electrodeArea: value / 10.0 })
                                }
                            }
                            Label { text: qsTr("电解池体积 (mL)"); font.pixelSize: 14; color: "#1D2129" }
                            SpinBox {
                                id: cellVolumeSpin
                                Layout.fillWidth: true
                                from: 1
                                to: 100000
                                onValueChanged: {
                                    if (root._syncingForm)
                                        return
                                    root.parameters = Object.assign({}, root.parameters,
                                                                 { cellVolume: value })
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: advSection.implicitHeight + 40
                    radius: 8
                    color: "#33F5F5F5"
                    border.width: 1
                    border.color: "#E8E8E8"
                    ColumnLayout {
                        id: advSection
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 16
                        RowLayout {
                            spacing: 8
                            SVG { width: 20; height: 20; iconName: "settings"; iconColor: Theme.inesaPrimaryBlue }
                            Label { text: qsTr("高级参数设置"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: irBox.implicitHeight + 32
                            radius: 8
                            color: "#FFFFFF"
                            border.width: 1
                            border.color: "#E8E8E8"
                            ColumnLayout {
                                id: irBox
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 12
                                CheckBox {
                                    text: qsTr("启用 iR 补偿")
                                    font.pixelSize: 14
                                    checked: parameters.iRCompensation === true
                                    onToggled: parameters = Object.assign({}, parameters, { iRCompensation: checked })
                                }
                                ColumnLayout {
                                    visible: parameters.iRCompensation === true
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Label { text: qsTr("补偿水平 (%)"); font.pixelSize: 14; color: "#1D2129" }
                                    SpinBox {
                                        id: compensationLevelSpin
                                        Layout.fillWidth: true
                                        from: 0
                                        to: 100
                                        stepSize: 5
                                        onValueChanged: {
                                            if (root._syncingForm)
                                                return
                                            root.parameters = Object.assign({}, root.parameters,
                                                                         { compensationLevel: value })
                                        }
                                    }
                                    Label { text: qsTr("推荐范围：80-95%"); font.pixelSize: 12; color: "#86909C" }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: smoothBox.implicitHeight + 32
                            radius: 8
                            color: "#FFFFFF"
                            border.width: 1
                            border.color: "#E8E8E8"
                            ColumnLayout {
                                id: smoothBox
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 12
                                CheckBox {
                                    text: qsTr("启用数据平滑")
                                    font.pixelSize: 14
                                    checked: parameters.dataSmoothing === true
                                    onToggled: parameters = Object.assign({}, parameters, { dataSmoothing: checked })
                                }
                                ComboBox {
                                    visible: parameters.dataSmoothing === true
                                    Layout.fillWidth: true
                                    model: [3, 5, 7, 9]
                                    currentIndex: [3,5,7,9].indexOf(parameters.smoothingPoints || 5)
                                    onActivated: parameters = Object.assign({}, parameters, { smoothingPoints: currentValue })
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: saveBox.implicitHeight + 32
                            radius: 8
                            color: "#FFFFFF"
                            border.width: 1
                            border.color: "#E8E8E8"
                            ColumnLayout {
                                id: saveBox
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 12
                                CheckBox {
                                    text: qsTr("启用自动保存")
                                    font.pixelSize: 14
                                    checked: parameters.autoSave !== false
                                    onToggled: parameters = Object.assign({}, parameters, { autoSave: checked })
                                }
                                ComboBox {
                                    visible: parameters.autoSave !== false
                                    Layout.fillWidth: true
                                    model: [
                                        { t: qsTr("60 秒"), v: 60 },
                                        { t: qsTr("120 秒"), v: 120 },
                                        { t: qsTr("300 秒 (5 分钟)"), v: 300 },
                                        { t: qsTr("600 秒 (10 分钟)"), v: 600 }
                                    ]
                                    textRole: "t"
                                    valueRole: "v"
                                    currentIndex: [60,120,300,600].indexOf(parameters.saveInterval || 300)
                                    onActivated: parameters = Object.assign({}, parameters, { saveInterval: currentValue })
                                }
                            }
                        }
                    }
                }

                EsInfoTip {
                    Layout.fillWidth: true
                    text: qsTr("序列参数设置将应用于该序列中的所有实验方法，锁定后不可修改")
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }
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
                border.color: "#E8E8E8"
                Label { anchors.centerIn: parent; text: qsTr("取消"); font.pixelSize: 14; color: "#1D2129" }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: okMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
                Label { anchors.centerIn: parent; text: qsTr("保存"); font.pixelSize: 14; color: "#FFFFFF" }
                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { root.saved(parameters); root.close() }
                }
            }
        }
    }
}
