import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

ColumnLayout {
    property var host

    Layout.fillWidth: true
    spacing: 16

    SVG {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 12
        width: 48; height: 48
        iconName: "pause"; iconColor: host.mutedColor; strokeWidth: 1.75; opacity: 0.3
    }
    Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("Pause模块运行时暂停，等待手动恢复")
        font.pixelSize: 14
        color: host.mutedColor
    }
    Label {
        Layout.fillWidth: true
        Layout.bottomMargin: 12
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("无需配置参数")
        font.pixelSize: 12
        color: host.mutedColor
    }
}
