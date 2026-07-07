import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.MethodLibrary 1.0

Item {
    id: root

    property string activeTab: "technical"
    property var tabs: [
        { id: "technical", label: qsTr("技术参数"), icon: "settings" },
        { id: "filter", label: qsTr("滤波器"), icon: "filter" },
        { id: "advanced", label: qsTr("高级"), icon: "slidersH" }
    ]

    signal tabSelected(string tabId)

    Layout.fillWidth: true
    Layout.preferredHeight: 48

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16

        Repeater {
            model: root.tabs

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
                        iconColor: root.activeTab === modelData.id ? MlDialogTheme.primaryColor : MlDialogTheme.mutedColor
                        strokeWidth: MlDialogTheme.iconStrokeWidth
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: root.activeTab === modelData.id ? MlDialogTheme.primaryColor : MlDialogTheme.mutedColor
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 2
                    color: MlDialogTheme.primaryColor
                    visible: root.activeTab === modelData.id
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tabSelected(modelData.id)
                }
            }
        }
    }
}
