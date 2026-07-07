import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.MethodLibrary 1.0

RowLayout {
    id: technicalPanel

    property var host
    property alias techTableHeight: techTable.implicitHeight

    width: parent ? parent.width : implicitWidth
    spacing: 16

    ColumnLayout {
        Layout.fillWidth: true
        Layout.preferredWidth: Math.floor(technicalPanel.width * 0.38)
        Layout.alignment: Qt.AlignTop
        spacing: 16

        Rectangle {
            id: techParamCard
            Layout.fillWidth: true
            radius: MlDialogTheme.dialogRadius
            color: MlDialogTheme.dialogBg
            border.width: 1
            border.color: MlDialogTheme.borderColor
            clip: true
            implicitHeight: techTable.implicitHeight

            Column {
                id: techTable
                width: parent.width

                Rectangle {
                    width: parent.width
                    height: 34
                    color: MlDialogTheme.tableHeaderBg

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 8

                        Label {
                            Layout.preferredWidth: (parent.width - 16) * host.techParamColRatio
                            text: qsTr("参数")
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: MlDialogTheme.fgColor
                        }
                        Label {
                            Layout.preferredWidth: (parent.width - 16) * host.techValueColRatio
                            text: qsTr("值")
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: MlDialogTheme.fgColor
                        }
                        Label {
                            Layout.preferredWidth: (parent.width - 16) * host.techDescColRatio
                            text: qsTr("说明")
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: MlDialogTheme.fgColor
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: MlDialogTheme.borderColor
                    }
                }

                Repeater {
                    model: host ? host.parameters : []

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: parent.width
                        height: 32
                        readonly property bool zebraStripe: index % 2 === 1
                        readonly property string fullDescription: host.paramFullDescription(modelData)
                        color: paramRowHover.hovered
                               ? MlDialogTheme.rowHoverBg
                               : (zebraStripe ? MlDialogTheme.rowZebraBg : "transparent")

                        HoverHandler { id: paramRowHover }

                        ToolTip {
                            visible: paramRowHover.hovered && fullDescription.length > 0
                            text: fullDescription
                            delay: 350
                        }

                        RowLayout {
                            id: paramRow
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 8

                            Label {
                                Layout.preferredWidth: (paramRow.width - 16) * host.techParamColRatio
                                text: String(modelData.name || "")
                                font.pixelSize: 12
                                color: MlDialogTheme.fgColor
                                elide: Text.ElideRight
                            }

                            Item {
                                Layout.preferredWidth: (paramRow.width - 16) * host.techValueColRatio
                                Layout.preferredHeight: 26

                                TextField {
                                    visible: modelData.type === "number"
                                    anchors.fill: parent
                                    readOnly: host.readOnly
                                    text: String(host.paramValues[modelData.name] ?? "")
                                    font.pixelSize: 12
                                    padding: 4
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: host.readOnly ? MlDialogTheme.mutedColor : MlDialogTheme.fgColor
                                    background: Rectangle {
                                        radius: 4
                                        border.width: 1
                                        border.color: MlDialogTheme.borderColor
                                        color: host.readOnly ? MlDialogTheme.readOnlyFieldBg : MlDialogTheme.dialogBg
                                    }
                                    onTextChanged: {
                                        if (host.readOnly)
                                            return
                                        var v = parseFloat(text)
                                        host.paramValues[modelData.name] = isNaN(v) ? text : v
                                    }
                                }

                                ComboBox {
                                    visible: modelData.type === "select"
                                    anchors.fill: parent
                                    enabled: !host.readOnly
                                    model: modelData.options || []
                                    font.pixelSize: 12
                                    Component.onCompleted: {
                                        var val = host.paramValues[modelData.name]
                                        currentIndex = Math.max(0, (modelData.options || []).indexOf(val))
                                    }
                                    onActivated: {
                                        if (!host.readOnly)
                                            host.paramValues[modelData.name] = currentText
                                    }
                                }

                                Rectangle {
                                    visible: modelData.type === "checkbox"
                                    anchors.fill: parent
                                    radius: 4
                                    color: host.readOnly ? MlDialogTheme.readOnlyFieldBg : MlDialogTheme.dialogBg

                                    CheckBox {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        enabled: !host.readOnly
                                        padding: 0
                                        leftPadding: 0
                                        rightPadding: 0
                                        topPadding: 0
                                        bottomPadding: 0
                                        scale: 0.82
                                        transformOrigin: Item.Left
                                        checked: !!host.paramValues[modelData.name]
                                        onToggled: {
                                            if (!host.readOnly)
                                                host.paramValues[modelData.name] = checked
                                        }
                                    }
                                }
                            }

                            Label {
                                Layout.preferredWidth: (paramRow.width - 16) * host.techDescColRatio
                                text: fullDescription
                                font.pixelSize: 11
                                color: MlDialogTheme.mutedColor
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: index < host.parameters.length - 1
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: MlDialogTheme.borderColor
                        }
                    }
                }
            }
        }

        MlInfoTip {
            id: paramTip
            title: qsTr("参数设置说明")
            lines: [
                qsTr("请根据实验需求设置合适的参数值"),
                qsTr("参数值必须在指定范围内"),
                qsTr("修改后点击\"保存参数\"使设置生效"),
                qsTr("点击\"重置\"恢复默认参数值")
            ]
        }
    }

    MlMethodDiagram {
        Layout.fillWidth: true
        Layout.preferredWidth: Math.floor(technicalPanel.width * 0.58)
        Layout.minimumWidth: 320
        Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
        Layout.preferredHeight: Math.max(320, techTable.implicitHeight + paramTip.implicitHeight + 48)
        diagramId: host ? host.diagramId : ""
    }
}
