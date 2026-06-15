import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

Popup {
    id: root

    signal confirmed(string name, string copySourceId)

    property string channelLabel: "1"
    property string defaultName: ""
    property string createMode: "blank"
    property string copySourceId: ""

    readonly property var copySequences: ExperimentSequenceStore.sequencesForCopy

    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color primaryColor: Theme.inesaPrimaryBlue
    readonly property color primaryTint: "#0D206DB1"
    readonly property color mutedBg: "#F5F5F5"

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: parent ? Math.min(512, Math.round(parent.width * 0.9)) : 512
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - implicitHeight) / 2) : 0

    function resetForm() {
        createMode = "blank"
        copySourceId = ""
        nameField.text = root.defaultName
    }

    function syncCopySelection() {
        if (!copySourceId)
            return
        for (var i = 0; i < copySequences.length; ++i) {
            if (copySequences[i].id === copySourceId)
                return
        }
        copySourceId = ""
    }

    function confirmCreate() {
        const trimmed = nameField.text.trim()
        if (!trimmed)
            return
        if (createMode === "copy" && !copySourceId)
            return
        root.confirmed(trimmed, createMode === "copy" ? copySourceId : "")
        root.close()
    }

    onOpened: {
        resetForm()
        syncCopySelection()
    }

    Connections {
        target: ExperimentSequenceStore
        function onChannelDataChanged() {
            root.syncCopySelection()
        }
    }

    Overlay.modal: Rectangle { color: "#80000000" }

    background: Rectangle {
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: root.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        // 头部 px-6 py-4
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 16

            Label {
                Layout.fillWidth: true
                text: qsTr("创建新序列")
                font.pixelSize: 18
                font.weight: Font.Medium
                color: root.fgColor
            }

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 8
                color: closeMouse.containsMouse ? root.mutedBg : "transparent"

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
                    onClicked: root.close()
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        // 内容 p-6 space-y-5
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 24
            Layout.bottomMargin: 24
            spacing: 20

            // 序列名称
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.bottomMargin: 8
                    text: qsTr("序列名称")
                    font.pixelSize: 14
                    color: root.fgColor
                }

                TextField {
                    id: nameField
                    Layout.fillWidth: true
                    placeholderText: qsTr("请输入序列名称")
                    font.pixelSize: 14
                    color: root.fgColor
                    padding: 8
                    leftPadding: 16
                    rightPadding: 16
                    selectByMouse: true

                    background: Rectangle {
                        radius: 8
                        border.width: 1
                        border.color: nameField.activeFocus ? root.primaryColor : root.borderColor
                        color: "#FFFFFF"
                    }

                    onAccepted: root.confirmCreate()
                }

                Label {
                    Layout.topMargin: 6
                    text: qsTr("在通道 %1 上创建新的实验序列").arg(root.channelLabel)
                    font.pixelSize: 12
                    color: root.mutedColor
                }
            }

            // 创建方式
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.bottomMargin: 8
                    text: qsTr("创建方式")
                    font.pixelSize: 14
                    color: root.fgColor
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: blankCardCol.implicitHeight + 32
                        radius: 8
                        border.width: 1
                        border.color: root.createMode === "blank"
                            ? root.primaryColor
                            : (blankMouse.containsMouse ? "#66206DB1" : root.borderColor)
                        color: root.createMode === "blank" ? root.primaryTint : "#FFFFFF"

                        ColumnLayout {
                            id: blankCardCol
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 0

                            SVG {
                                Layout.bottomMargin: 8
                                width: 20
                                height: 20
                                iconName: "plus"
                                iconColor: root.createMode === "blank" ? root.primaryColor : root.mutedColor
                            }

                            Label {
                                text: qsTr("空白序列")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: root.fgColor
                            }

                            Label {
                                Layout.topMargin: 2
                                text: qsTr("从零开始构建实验序列")
                                font.pixelSize: 12
                                color: root.mutedColor
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            id: blankMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.createMode = "blank"
                                root.copySourceId = ""
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: copyCardCol.implicitHeight + 32
                        radius: 8
                        border.width: 1
                        border.color: root.createMode === "copy"
                            ? root.primaryColor
                            : (copyMouse.containsMouse ? "#66206DB1" : root.borderColor)
                        color: root.createMode === "copy" ? root.primaryTint : "#FFFFFF"

                        ColumnLayout {
                            id: copyCardCol
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 0

                            SVG {
                                Layout.bottomMargin: 8
                                width: 20
                                height: 20
                                iconName: "copy"
                                iconColor: root.createMode === "copy" ? root.primaryColor : root.mutedColor
                            }

                            Label {
                                text: qsTr("复制已有序列")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: root.fgColor
                            }

                            Label {
                                Layout.topMargin: 2
                                text: qsTr("从现有序列复制步骤与参数")
                                font.pixelSize: 12
                                color: root.mutedColor
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            id: copyMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.createMode = "copy"
                        }
                    }
                }
            }

            // 复制模式：选择源序列
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                visible: root.createMode === "copy"

                Label {
                    Layout.bottomMargin: 8
                    text: qsTr("选择复制来源")
                    font.pixelSize: 14
                    color: root.fgColor
                }

                ScrollView {
                    id: copyScroll
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(192, copyListCol.implicitHeight)
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        id: copyListCol
                        width: copyScroll.availableWidth > 0 ? copyScroll.availableWidth : copyScroll.width
                        spacing: 6

                        Repeater {
                            model: root.copySequences

                            delegate: Rectangle {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                radius: 8
                                border.width: 1
                                border.color: root.copySourceId === modelData.id
                                    ? root.primaryColor
                                    : (sourceMouse.containsMouse ? "#4D206DB1" : root.borderColor)
                                color: root.copySourceId === modelData.id ? root.primaryTint : "#FFFFFF"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Label {
                                            text: modelData.name
                                            font.pixelSize: 14
                                            color: root.fgColor
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        Label {
                                            text: qsTr("%1 步骤").arg(modelData.stepCount || 0)
                                            font.pixelSize: 12
                                            color: root.mutedColor
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredHeight: 20
                                        Layout.preferredWidth: channelBadge.implicitWidth + 16
                                        radius: 4
                                        color: root.mutedBg

                                        Label {
                                            id: channelBadge
                                            anchors.centerIn: parent
                                            text: qsTr("通道 %1").arg(Number(modelData.channelId) + 1)
                                            font.pixelSize: 11
                                            color: root.mutedColor
                                        }
                                    }
                                }

                                MouseArea {
                                    id: sourceMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.copySourceId = modelData.id
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }

        // 底部 px-6 py-4 gap-3
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 16
            Layout.bottomMargin: 16
            spacing: 12

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: cancelLabel.implicitWidth + 48
                radius: 8
                color: cancelMouse.containsMouse ? "#80F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: root.borderColor

                Label {
                    id: cancelLabel
                    anchors.centerIn: parent
                    text: qsTr("取消")
                    font.pixelSize: 14
                    color: root.fgColor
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
                Layout.preferredHeight: 36
                Layout.preferredWidth: okLabel.implicitWidth + 48
                radius: 8
                color: okMouse.containsMouse ? "#1A5A93" : root.primaryColor

                Label {
                    id: okLabel
                    anchors.centerIn: parent
                    text: qsTr("创建")
                    font.pixelSize: 14
                    color: "#FFFFFF"
                }

                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.confirmCreate()
                }
            }
        }
    }
}
