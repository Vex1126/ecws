import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.MethodLibrary 1.0

Rectangle {
    id: root

    property var methodData: ({})
    property bool isFavorite: false

    signal favoriteToggled()
    signal viewRequested()
    signal editRequested()
    signal copyRequested()
    signal deleteRequested()

    radius: 8
    color: rowMouse.containsMouse ? "#0D206DB1" : "#33F5F5F5"
    border.width: 1
    border.color: rowMouse.containsMouse ? "#80206DB1" : "#E8E8E8"
    implicitHeight: methodColumn.implicitHeight + 32

    readonly property bool isSystem: String(methodData.type || "") === "system"
    readonly property string category: String(methodData.category || "")
    readonly property string displayNameShort: {
        var code = String(methodData.methodCode || "")
        return code.length > 0 ? code : String(methodData.nameEn || "")
    }

    function categoryStyle(cat) {
        switch (cat) {
        case "伏安法":
        case "交流法":
        case "自定义":
            return { bg: "#1A206DB1", text: Theme.inesaPrimaryBlue, border: "#4D206DB1" }
        case "阶跃法":
        case "阻抗法":
            return { bg: "#1A59B7BE", text: "#59B7BE", border: "#4D59B7BE" }
        case "计时法":
        case "噪声法":
            return { bg: "#1AFF7D00", text: "#FF7D00", border: "#4DFF7D00" }
        case "脉冲法":
            return { bg: "#1A52C41A", text: "#52C41A", border: "#4D52C41A" }
        case "库仑法":
            return { bg: "#1A6D7C94", text: "#6D7C94", border: "#4D6D7C94" }
        default:
            return { bg: "#33F5F5F5", text: "#86909C", border: "#E8E8E8" }
        }
    }

    readonly property var catStyle: categoryStyle(category)

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    RowLayout {
        id: methodColumn
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        Rectangle {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            Layout.alignment: Qt.AlignTop
            radius: 8
            color: isSystem ? "#1A206DB1" : "#1A59B7BE"

            SVG {
                visible: String(methodData.icon || "") !== "star"
                anchors.centerIn: parent
                width: 24
                height: 24
                iconName: String(methodData.icon || "flaskConical")
                iconColor: isSystem ? Theme.inesaPrimaryBlue : "#59B7BE"
                strokeWidth: 1.5
            }

            MlStarIcon {
                visible: String(methodData.icon || "") === "star"
                anchors.centerIn: parent
                filled: true
                size: 24
                color: "#59B7BE"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Row {
                    spacing: 8
                    Label {
                        text: String(methodData.name || "")
                        font.pixelSize: 15
                        font.weight: Font.Medium
                        color: "#1D2129"
                    }
                    MlStarIcon {
                        visible: isFavorite
                        filled: true
                        size: 16
                        color: "#FF7D00"
                    }
                }

                Label {
                    text: displayNameShort
                    font.pixelSize: 13
                    color: "#86909C"
                }

                Rectangle {
                    radius: 4
                    color: catStyle.bg
                    border.width: 1
                    border.color: catStyle.border
                    implicitWidth: catBadge.implicitWidth + 16
                    implicitHeight: 22

                    Label {
                        id: catBadge
                        anchors.centerIn: parent
                        text: category
                        font.pixelSize: 12
                        color: catStyle.text
                    }
                }

                Rectangle {
                    visible: isSystem
                    radius: 4
                    color: "#33F5F5F5"
                    border.width: 1
                    border.color: "#E8E8E8"
                    implicitWidth: sysBadge.implicitWidth + 16
                    implicitHeight: 22

                    Row {
                        id: sysBadge
                        anchors.centerIn: parent
                        spacing: 4

                        SVG {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12
                            height: 12
                            iconName: "lock"
                            iconColor: "#86909C"
                            strokeWidth: 1.5
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("系统")
                            font.pixelSize: 12
                            color: "#86909C"
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Label {
                Layout.fillWidth: true
                text: String(methodData.description || "")
                font.pixelSize: 13
                color: "#86909C"
                wrapMode: Text.WordWrap
            }

            Row {
                spacing: 16

                Row {
                    spacing: 6
                    SVG {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14
                        height: 14
                        iconName: "flaskConical"
                        iconColor: "#86909C"
                        strokeWidth: 1.5
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("编号: ") + String(methodData.id || "")
                        font.pixelSize: 12
                        color: "#86909C"
                    }
                }

                Row {
                    spacing: 6
                    SVG {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14
                        height: 14
                        iconName: "barChart3"
                        iconColor: "#86909C"
                        strokeWidth: 1.5
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(methodData.parameters || 0) + qsTr(" 个参数")
                        font.pixelSize: 12
                        color: "#86909C"
                    }
                }

                Label {
                    visible: methodData.createdBy !== undefined && String(methodData.createdBy).length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("创建者: ") + String(methodData.createdBy || "")
                    font.pixelSize: 12
                    color: "#86909C"
                }

                Label {
                    visible: methodData.lastModified !== undefined && String(methodData.lastModified).length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("修改: ") + String(methodData.lastModified || "")
                    font.pixelSize: 12
                    color: "#86909C"
                }
            }
        }

        Row {
            Layout.alignment: Qt.AlignTop
            spacing: 8

            MlFavoriteButton {
                active: isFavorite
                onTriggered: root.favoriteToggled()
            }

            MlIconButton {
                iconName: "eye"
                toolTip: qsTr("查看")
                onTriggered: root.viewRequested()
            }

            MlIconButton {
                iconName: "pencil"
                toolTip: qsTr("编辑")
                onTriggered: root.editRequested()
            }

            MlIconButton {
                iconName: "copy"
                toolTip: qsTr("复制")
                onTriggered: root.copyRequested()
            }

            MlIconButton {
                visible: !isSystem
                iconName: "trash"
                iconColor: "#F53F3F"
                hoverDestructive: true
                toolTip: qsTr("删除")
                onTriggered: root.deleteRequested()
            }
        }
    }
}
