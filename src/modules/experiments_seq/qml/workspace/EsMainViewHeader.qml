import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

RowLayout {
    id: root

    property var host

    width: parent ? parent.width : implicitWidth
    spacing: 0

    RowLayout {
        spacing: 12

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            radius: 8
            color: backMouse.containsMouse ? "#F0F0F0" : "#FAFAFA"
            SVG {
                anchors.centerIn: parent
                width: 20
                height: 20
                iconName: "chevronLeft"
                iconColor: "#1D2129"
                strokeWidth: 1.5
            }
            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (host)
                        host.backRequested()
                }
            }
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Label {
                padding: 0
                text: qsTr("实验序列管理")
                font.pixelSize: 18
                font.weight: Font.Medium
                color: "#1D2129"
            }
            Label {
                padding: 0
                text: qsTr("可视化构建复杂实验序列 - 支持循环、跳转、条件联动")
                font.pixelSize: 14
                color: "#86909C"
            }
        }
    }
}
