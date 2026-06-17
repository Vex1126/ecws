import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    id: root

    property var host
    property string createMode: "blank"

    signal modeSelected(string mode)

    Layout.fillWidth: true
    spacing: 0

    Label {
        Layout.bottomMargin: 8
        text: qsTr("创建方式")
        font.pixelSize: 14
        color: host ? host.fgColor : EsDialogTheme.fgColor
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 12
        rowSpacing: 12

        Repeater {
            model: [
                { mode: "blank", icon: "plus", title: qsTr("空白序列"), description: qsTr("从零开始构建实验序列") },
                { mode: "copy", icon: "copy", title: qsTr("复制已有序列"), description: qsTr("从现有序列复制步骤与参数") }
            ]

            delegate: Rectangle {
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: cardCol.implicitHeight + 32
                radius: EsDialogTheme.dialogRadius
                border.width: 1
                border.color: root.createMode === modelData.mode
                    ? (host ? host.primaryColor : EsDialogTheme.primaryColor)
                    : (cardMouse.containsMouse ? "#66206DB1" : (host ? host.borderColor : EsDialogTheme.borderColor))
                color: root.createMode === modelData.mode
                    ? (host ? host.primaryTint : EsDialogTheme.primaryTint)
                    : EsDialogTheme.dialogBg

                ColumnLayout {
                    id: cardCol
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 0

                    SVG {
                        Layout.bottomMargin: 8
                        width: 20
                        height: 20
                        iconName: modelData.icon
                        iconColor: root.createMode === modelData.mode
                            ? (host ? host.primaryColor : EsDialogTheme.primaryColor)
                            : (host ? host.mutedColor : EsDialogTheme.mutedColor)
                    }

                    Label {
                        text: modelData.title
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: host ? host.fgColor : EsDialogTheme.fgColor
                    }

                    Label {
                        Layout.topMargin: 2
                        text: modelData.description
                        font.pixelSize: 12
                        color: host ? host.mutedColor : EsDialogTheme.mutedColor
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.modeSelected(modelData.mode)
                }
            }
        }
    }
}
