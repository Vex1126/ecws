import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

Popup {
    id: root

    property string methodId: ""
    property string methodName: ""
    property string methodNameEn: ""
    property var paramValues: ({})

    signal saveRequested(var parameters)

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    padding: 0
    anchors.centerIn: Overlay.overlay
    width: Math.min(Overlay.overlay ? Overlay.overlay.width * 0.9 : 960, 960)
    height: Math.min(Overlay.overlay ? Overlay.overlay.height * 0.9 : 800, 800)

    property string activeTab: "technical"
    property var parameters: []
    property var initialValues: ({})

    background: Rectangle {
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
    }

    function reloadParameters() {
        parameters = MethodLibraryStore.parameterConfig(methodId, methodNameEn)
        var values = {}
        for (var i = 0; i < parameters.length; ++i) {
            var p = parameters[i]
            values[p.name] = p.defaultValue
        }
        initialValues = values
        paramValues = values
    }

    function resetValues() {
        paramValues = JSON.parse(JSON.stringify(initialValues))
    }

    onOpened: reloadParameters()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 72
            Layout.leftMargin: 24
            Layout.rightMargin: 24

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Label {
                    text: methodName + qsTr(" - 参数编辑")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: "#1D2129"
                }

                Label {
                    text: methodNameEn + qsTr(" - 方法参数设置")
                    font.pixelSize: 14
                    color: "#86909C"
                }
            }

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"

                SVG {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconName: "close"
                    iconColor: "#86909C"
                    strokeWidth: 1.5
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

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

        Row {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            spacing: 16

            Repeater {
                model: [
                    { id: "technical", label: qsTr("技术参数"), icon: "settings" },
                    { id: "filter", label: qsTr("滤波器"), icon: "slidersH" },
                    { id: "advanced", label: qsTr("高级"), icon: "slidersH" }
                ]

                delegate: Item {
                    required property var modelData
                    width: tabRow.implicitWidth + 32
                    height: 48

                    Row {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: 8

                        SVG {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            iconName: modelData.icon
                            iconColor: root.activeTab === modelData.id ? Theme.inesaPrimaryBlue : "#86909C"
                            strokeWidth: 1.5
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: root.activeTab === modelData.id ? Theme.inesaPrimaryBlue : "#86909C"
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 2
                        color: Theme.inesaPrimaryBlue
                        visible: root.activeTab === modelData.id
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = modelData.id
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: tabContent.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Item {
                id: tabContent
                width: parent.width - 48
                x: 24
                y: 24
                implicitHeight: activeTab === "technical" ? technicalPanel.implicitHeight
                                : (activeTab === "filter" ? filterPanel.implicitHeight : advancedPanel.implicitHeight)

                Column {
                    id: technicalPanel
                    width: parent.width
                    visible: root.activeTab === "technical"
                    spacing: 16

                    Rectangle {
                        width: parent.width
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"
                        implicitHeight: techTable.implicitHeight

                        Column {
                            id: techTable
                            width: parent.width

                            Rectangle {
                                width: parent.width
                                height: 44
                                color: "#80F5F5F5"
                                border.width: 1
                                border.color: "#E8E8E8"

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16

                                    Label { width: parent.width * 0.25; anchors.verticalCenter: parent.verticalCenter; text: qsTr("参数"); font.pixelSize: 14; font.weight: Font.Medium; color: "#1D2129" }
                                    Label { width: parent.width * 0.35; anchors.verticalCenter: parent.verticalCenter; text: qsTr("范围"); font.pixelSize: 14; font.weight: Font.Medium; color: "#1D2129" }
                                    Label { width: parent.width * 0.40; anchors.verticalCenter: parent.verticalCenter; text: qsTr("说明"); font.pixelSize: 14; font.weight: Font.Medium; color: "#1D2129" }
                                }
                            }

                            Repeater {
                                model: root.parameters

                                delegate: Rectangle {
                                    required property var modelData
                                    width: parent.width
                                    height: 52
                                    color: modelData.highlight ? "#0DFF7D00" : "transparent"
                                    border.width: 1
                                    border.color: "#E8E8E8"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        spacing: 8

                                        Label {
                                            Layout.preferredWidth: parent.width * 0.25
                                            text: String(modelData.name || "")
                                            font.pixelSize: 14
                                            color: "#1D2129"
                                            elide: Text.ElideRight
                                        }

                                        Item {
                                            Layout.preferredWidth: parent.width * 0.35

                                            TextField {
                                                visible: modelData.type === "number"
                                                anchors.fill: parent
                                                text: String(root.paramValues[modelData.name] ?? "")
                                                font.pixelSize: 13
                                                padding: 6
                                                background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8"; color: "#FFFFFF" }
                                                onTextChanged: {
                                                    var v = parseFloat(text)
                                                    root.paramValues[modelData.name] = isNaN(v) ? text : v
                                                }
                                            }

                                            ComboBox {
                                                visible: modelData.type === "select"
                                                anchors.fill: parent
                                                model: modelData.options || []
                                                font.pixelSize: 13
                                                Component.onCompleted: {
                                                    var val = root.paramValues[modelData.name]
                                                    currentIndex = Math.max(0, (modelData.options || []).indexOf(val))
                                                }
                                                onActivated: root.paramValues[modelData.name] = currentText
                                            }

                                            Row {
                                                visible: modelData.type === "checkbox"
                                                spacing: 8
                                                anchors.verticalCenter: parent.verticalCenter

                                                CheckBox {
                                                    checked: !!root.paramValues[modelData.name]
                                                    onToggled: root.paramValues[modelData.name] = checked
                                                }

                                                Label {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: root.paramValues[modelData.name] ? qsTr("勾选") : qsTr("取消")
                                                    font.pixelSize: 13
                                                    color: "#86909C"
                                                }
                                            }
                                        }

                                        Label {
                                            Layout.fillWidth: true
                                            text: String(modelData.description || "")
                                            font.pixelSize: 13
                                            color: "#86909C"
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        radius: 8
                        color: "#1A59B7BE"
                        border.width: 1
                        border.color: "#4D59B7BE"
                        implicitHeight: tipCol.implicitHeight + 32

                        Column {
                            id: tipCol
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 4

                            Label { text: qsTr("参数设置说明"); font.pixelSize: 13; font.weight: Font.Medium; color: "#59B7BE" }
                            Label { text: "• " + qsTr("请根据实验需求设置合适的参数值"); font.pixelSize: 12; color: "#86909C" }
                            Label { text: "• " + qsTr("参数值必须在指定范围内"); font.pixelSize: 12; color: "#86909C" }
                            Label { text: "• " + qsTr("修改后点击\"保存参数\"使设置生效"); font.pixelSize: 12; color: "#86909C" }
                            Label { text: "• " + qsTr("点击\"重置\"恢复默认参数值"); font.pixelSize: 12; color: "#86909C" }
                        }
                    }
                }

                Column {
                    id: filterPanel
                    width: parent.width
                    visible: root.activeTab === "filter"
                    spacing: 16

                    Rectangle {
                        width: parent.width
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"
                        implicitHeight: filterBody.implicitHeight + 48

                        ColumnLayout {
                            id: filterBody
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 16

                            Row {
                                spacing: 8
                                SVG { width: 20; height: 20; iconName: "slidersH"; iconColor: Theme.inesaPrimaryBlue; strokeWidth: 1.5 }
                                Label { text: qsTr("滤波器设置"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 16
                                rowSpacing: 16

                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("模拟滤波器"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不使用"), qsTr("低通滤波器"), qsTr("高通滤波器"), qsTr("带通滤波器")] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("截止频率 (Hz)"); font.pixelSize: 14; color: "#1D2129" }
                                    TextField { Layout.fillWidth: true; placeholderText: "1000"; font.pixelSize: 14; padding: 8; background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" } } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("数字滤波器"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不使用"), qsTr("移动平均"), qsTr("中值滤波"), "Savitzky-Golay"] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("滤波窗口"); font.pixelSize: 14; color: "#1D2129" }
                                    TextField { Layout.fillWidth: true; placeholderText: "5"; font.pixelSize: 14; padding: 8; background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" } } }
                            }

                            Row {
                                spacing: 8
                                CheckBox { }
                                Label { text: qsTr("启用自适应滤波"); font.pixelSize: 14; color: "#1D2129" }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                radius: 8
                                color: "#1A59B7BE"
                                border.width: 1
                                border.color: "#4D59B7BE"
                                implicitHeight: filterTip.implicitHeight + 32

                                Column {
                                    id: filterTip
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 4
                                    Label { text: qsTr("滤波器说明"); font.pixelSize: 13; font.weight: Font.Medium; color: "#59B7BE" }
                                    Label { text: "• " + qsTr("滤波器可以有效降低测量噪声"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("截止频率应根据信号特性选择"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("过度滤波可能导致信号失真"); font.pixelSize: 12; color: "#86909C" }
                                }
                            }
                        }
                    }
                }

                Column {
                    id: advancedPanel
                    width: parent.width
                    visible: root.activeTab === "advanced"
                    spacing: 16

                    Rectangle {
                        width: parent.width
                        radius: 8
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: "#E8E8E8"
                        implicitHeight: advBody.implicitHeight + 48

                        ColumnLayout {
                            id: advBody
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 16

                            Row {
                                spacing: 8
                                SVG { width: 20; height: 20; iconName: "slidersH"; iconColor: Theme.inesaPrimaryBlue; strokeWidth: 1.5 }
                                Label { text: qsTr("高级设置"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 16
                                rowSpacing: 16

                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("iR补偿方式"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不补偿"), qsTr("正反馈补偿"), qsTr("电流中断法"), qsTr("EIS测定补偿")] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("补偿比例 (%)"); font.pixelSize: 14; color: "#1D2129" }
                                    TextField { Layout.fillWidth: true; placeholderText: "85"; font.pixelSize: 14; padding: 8; background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" } } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("数据存储格式"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("二进制格式(.bin)"), qsTr("文本格式(.txt)"), qsTr("CSV格式(.csv)"), qsTr("Excel格式(.xlsx)")] } }
                                ColumnLayout { Layout.fillWidth: true; Label { text: qsTr("数据压缩"); font.pixelSize: 14; color: "#1D2129" }
                                    ComboBox { Layout.fillWidth: true; model: [qsTr("不压缩"), "ZIP" + qsTr("压缩"), "GZIP" + qsTr("压缩")] } }
                            }

                            Column {
                                spacing: 8

                                Row {
                                    spacing: 8
                                    CheckBox { checked: true }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("自动保存实验数据")
                                        font.pixelSize: 14
                                        color: "#1D2129"
                                    }
                                }

                                Row {
                                    spacing: 8
                                    CheckBox { }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("记录环境参数（温度、湿度等）")
                                        font.pixelSize: 14
                                        color: "#1D2129"
                                    }
                                }

                                Row {
                                    spacing: 8
                                    CheckBox { checked: true }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("生成实验报告")
                                        font.pixelSize: 14
                                        color: "#1D2129"
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Label { text: qsTr("备注信息"); font.pixelSize: 14; color: "#1D2129" }
                                TextArea {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 80
                                    placeholderText: qsTr("输入实验备注...")
                                    font.pixelSize: 14
                                    wrapMode: TextArea.Wrap
                                    background: Rectangle { radius: 4; border.width: 1; border.color: "#E8E8E8" }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                radius: 8
                                color: "#1A59B7BE"
                                border.width: 1
                                border.color: "#4D59B7BE"
                                implicitHeight: advTip.implicitHeight + 32

                                Column {
                                    id: advTip
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 4
                                    Label { text: qsTr("高级设置说明"); font.pixelSize: 13; font.weight: Font.Medium; color: "#59B7BE" }
                                    Label { text: "• " + qsTr("iR补偿可减小溶液电阻的影响"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("补偿比例过高可能导致系统不稳定"); font.pixelSize: 12; color: "#86909C" }
                                    Label { text: "• " + qsTr("建议保存原始数据以便后续分析"); font.pixelSize: 12; color: "#86909C" }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#E8E8E8"
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 12

            Rectangle {
                Layout.preferredWidth: resetRow.implicitWidth + 32
                Layout.preferredHeight: 36
                radius: 8
                color: resetMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                Row {
                    id: resetRow
                    anchors.centerIn: parent
                    spacing: 8

                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "refresh"; iconColor: "#1D2129"; strokeWidth: 1.5 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("重置"); font.pixelSize: 14; color: "#1D2129" }
                }

                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.resetValues()
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: cancelBtn.implicitWidth + 48
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                Label {
                    id: cancelBtn
                    anchors.centerIn: parent
                    text: qsTr("取消")
                    font.pixelSize: 14
                    color: "#1D2129"
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }

            Rectangle {
                Layout.preferredWidth: saveRow.implicitWidth + 48
                Layout.preferredHeight: 36
                radius: 8
                color: saveMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue

                Row {
                    id: saveRow
                    anchors.centerIn: parent
                    spacing: 8

                    SVG { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; iconName: "save"; iconColor: "#FFFFFF"; strokeWidth: 1.5 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("保存参数"); font.pixelSize: 14; color: "#FFFFFF" }
                }

                MouseArea {
                    id: saveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.saveRequested(root.paramValues)
                        root.close()
                    }
                }
            }
        }
    }
}
