import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

Popup {
    id: root

    property var systemMethods: []

    signal createRequested(string baseMethodId, string name, string nameEn)

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    anchors.centerIn: Overlay.overlay
    width: Math.min(Overlay.overlay ? Overlay.overlay.width * 0.9 : 960, 960)
    height: Math.min(Overlay.overlay ? Overlay.overlay.height * 0.8 : 720, 720)

    background: Rectangle {
        radius: 8
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E8E8E8"
    }

    onOpened: {
        newMethodName = ""
        newMethodNameEn = ""
        selectedBaseMethod = null
    }

    property string newMethodName: ""
    property string newMethodNameEn: ""
    property var selectedBaseMethod: null

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 72
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Label {
                    text: qsTr("新建自定义方法")
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: "#1D2129"
                }

                Label {
                    text: qsTr("选择系统方法作为模板，创建自定义方法")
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

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#E8E8E8"
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: scrollColumn.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: scrollColumn
                width: parent.width - 48
                x: 24
                y: 24
                spacing: 24

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Label {
                        text: qsTr("1. 设置方法名称")
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: "#1D2129"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Label {
                            text: qsTr("方法名称（中文）")
                            font.pixelSize: 14
                            color: "#1D2129"
                        }

                        TextField {
                            Layout.fillWidth: true
                            placeholderText: qsTr("例如：优化的循环伏安法")
                            text: root.newMethodName
                            font.pixelSize: 14
                            padding: 10
                            background: Rectangle {
                                radius: 8
                                color: "#FFFFFF"
                                border.width: 1
                                border.color: parent.activeFocus ? "#80206DB1" : "#E8E8E8"
                            }
                            onTextChanged: root.newMethodName = text
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Label {
                            text: qsTr("方法名称（英文，可选）")
                            font.pixelSize: 14
                            color: "#1D2129"
                        }

                        TextField {
                            Layout.fillWidth: true
                            placeholderText: qsTr("例如：Optimized CV")
                            text: root.newMethodNameEn
                            font.pixelSize: 14
                            padding: 10
                            background: Rectangle {
                                radius: 8
                                color: "#FFFFFF"
                                border.width: 1
                                border.color: parent.activeFocus ? "#80206DB1" : "#E8E8E8"
                            }
                            onTextChanged: root.newMethodNameEn = text
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Label {
                        text: qsTr("2. 选择基础方法模板")
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: "#1D2129"
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: width >= 640 ? 2 : 1
                        columnSpacing: 12
                        rowSpacing: 12

                        Repeater {
                            model: root.systemMethods

                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                radius: 8
                                color: root.selectedBaseMethod
                                       && String(root.selectedBaseMethod.id) === String(modelData.id)
                                       ? "#1A206DB1" : "#FFFFFF"
                                border.width: 1
                                border.color: root.selectedBaseMethod
                                              && String(root.selectedBaseMethod.id) === String(modelData.id)
                                              ? Theme.inesaPrimaryBlue
                                              : (tplMouse.containsMouse ? "#80206DB1" : "#E8E8E8")

                                implicitHeight: tplRow.implicitHeight + 24

                                RowLayout {
                                    id: tplRow
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Rectangle {
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        radius: 8
                                        color: root.selectedBaseMethod
                                               && String(root.selectedBaseMethod.id) === String(modelData.id)
                                               ? "#33206DB1" : "#F5F5F5"

                                        SVG {
                                            anchors.centerIn: parent
                                            width: 20
                                            height: 20
                                            iconName: String(modelData.icon || "activity")
                                            iconColor: root.selectedBaseMethod
                                                       && String(root.selectedBaseMethod.id) === String(modelData.id)
                                                       ? Theme.inesaPrimaryBlue : "#86909C"
                                            strokeWidth: 1.5
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Label {
                                            text: String(modelData.name || "")
                                            font.pixelSize: 14
                                            font.weight: Font.Medium
                                            color: "#1D2129"
                                        }

                                        Label {
                                            text: (String(modelData.methodCode || modelData.nameEn || ""))
                                                  + " • " + String(modelData.category || "")
                                            font.pixelSize: 12
                                            color: "#86909C"
                                        }
                                    }
                                }

                                MouseArea {
                                    id: tplMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.selectedBaseMethod = modelData
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: root.selectedBaseMethod !== null
                    Layout.fillWidth: true
                    Layout.preferredHeight: selectedBox.implicitHeight + 24
                    radius: 8
                    color: "#1A59B7BE"
                    border.width: 1
                    border.color: "#4D59B7BE"

                    ColumnLayout {
                        id: selectedBox
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4

                        Label {
                            text: qsTr("已选择基础方法")
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: "#59B7BE"
                        }

                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: root.selectedBaseMethod
                                  ? (String(root.selectedBaseMethod.name) + " ("
                                     + String(root.selectedBaseMethod.methodCode
                                              || root.selectedBaseMethod.nameEn) + ") - "
                                     + qsTr("将复制其参数配置"))
                                  : ""
                            font.pixelSize: 13
                            color: "#1D2129"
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
            Layout.rightMargin: 24
            spacing: 12

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: cancelLabel.implicitWidth + 48
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"

                Label {
                    id: cancelLabel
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
                Layout.preferredWidth: createLabel.implicitWidth + 48
                Layout.preferredHeight: 36
                radius: 8
                opacity: canCreate ? 1.0 : 0.6
                color: canCreate
                       ? (createMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue)
                       : "#F5F5F5"

                readonly property bool canCreate: root.selectedBaseMethod !== null
                                                  && root.newMethodName.trim().length > 0

                Label {
                    id: createLabel
                    anchors.centerIn: parent
                    text: qsTr("创建方法")
                    font.pixelSize: 14
                    color: parent.canCreate ? "#FFFFFF" : "#86909C"
                }

                MouseArea {
                    id: createMouse
                    anchors.fill: parent
                    hoverEnabled: parent.canCreate
                    enabled: parent.canCreate
                    cursorShape: parent.canCreate ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        root.createRequested(String(root.selectedBaseMethod.id),
                                             root.newMethodName.trim(),
                                             root.newMethodNameEn.trim())
                        root.close()
                    }
                }
            }
        }
    }
}
