import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

ColumnLayout {
    property var host
    property var step: null

    Layout.fillWidth: true
    spacing: 12

    SVG {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 12
        width: 48; height: 48
        iconName: "flaskConical"; iconColor: host.primaryColor; opacity: 0.5
    }
    Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: step ? step.name : ""
        font.pixelSize: 14
        font.weight: Font.Medium
        color: host.fgColor
    }
    Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("方法参数需要在方法编辑器中配置")
        font.pixelSize: 13
        color: host.mutedColor
    }
    Label {
        Layout.fillWidth: true
        Layout.bottomMargin: 12
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("可在\"方法库\"模块中编辑此方法的详细参数")
        font.pixelSize: 12
        color: host.mutedColor
    }
}
