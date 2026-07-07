import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.MethodLibrary 1.0

ColumnLayout {
    property var host
    property int layoutWidth: 896

    Layout.fillWidth: true
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    Layout.bottomMargin: 24
    spacing: 12

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        RowLayout {
            spacing: 8
            SVG { width: 20; height: 20; iconName: "flaskConical"; iconColor: host.primaryColor; strokeWidth: host.iconStrokeWidth }
            Label {
                text: qsTr("实验方法库")
                font.pixelSize: 16
                font.weight: Font.Medium
                color: host.fgColor
            }
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            Layout.preferredWidth: 256
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            radius: 8
            border.width: 1
            border.color: host.borderColor
            color: "#FFFFFF"

            SVG {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                iconName: "search"
                iconColor: host.mutedColor
                strokeWidth: host.iconStrokeWidth
            }

            TextField {
                anchors.fill: parent
                anchors.leftMargin: 40
                anchors.rightMargin: 16
                placeholderText: qsTr("搜索方法...")
                font.pixelSize: 13
                color: host.fgColor
                text: host.searchQuery
                background: Item {}
                onTextChanged: host.searchQuery = text
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: host.categories

            delegate: MlCategoryChip {
                required property var modelData
                text: host.categoryLabels[modelData] || modelData
                selected: host.selectedCategory === modelData
                onTriggered: host.selectedCategory = modelData
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: layoutWidth >= 768 ? 2 : 1
        columnSpacing: 12
        rowSpacing: 12
        visible: host.methodResults.length > 0

        Repeater {
            model: host.methodResults

            delegate: Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: methRow.implicitHeight + 24
                radius: 8
                border.width: 1
                property var meth: modelData
                property bool isCustom: String(meth.type || "") === "custom"
                                    || String(meth.id || "").startsWith("USR-")
                border.color: isCustom
                    ? (methMouse.containsMouse ? host.accentColor : "#8036CFC9")
                    : (methMouse.containsMouse ? host.moduleHoverBorder("primary") : host.borderColor)
                color: methMouse.containsMouse
                    ? (isCustom ? "#0D36CFC9" : host.primaryTint)
                    : "#FFFFFF"

                RowLayout {
                    id: methRow
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        radius: 8
                        color: isCustom ? "#1A36CFC9" : "#1A206DB1"

                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: "flaskConical"
                            iconColor: isCustom ? host.accentColor : host.primaryColor
                            strokeWidth: host.iconStrokeWidth
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            spacing: 8

                            Label {
                                text: String(meth.name || "")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: host.fgColor
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                visible: isCustom
                                radius: 4
                                color: "#1A36CFC9"
                                border.width: 1
                                border.color: "#4D36CFC9"
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: customTag.implicitWidth + 12

                                Label {
                                    id: customTag
                                    anchors.centerIn: parent
                                    text: qsTr("自定义")
                                    font.pixelSize: 10
                                    color: host.accentColor
                                }
                            }
                        }

                        Label {
                            text: {
                                var code = String(meth.methodCode || "")
                                if (code.length === 0)
                                    code = String(meth.id || "")
                                return code + " • " + String(meth.category || "")
                            }
                            font.pixelSize: 12
                            color: host.mutedColor
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }

                MouseArea {
                    id: methMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.pickMethod(meth)
                }
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 120
        visible: host.methodResults.length === 0

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12

            SVG {
                Layout.alignment: Qt.AlignHCenter
                width: 48
                height: 48
                iconName: "flaskConical"
                iconColor: host.mutedColor
                opacity: 0.3
                strokeWidth: host.iconStrokeWidth
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("未找到匹配的方法")
                font.pixelSize: 14
                color: host.mutedColor
            }
        }
    }
}
