import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 方法总览条：关键只读参量 + 简易时间条（与梯度程序同皮肤色系）
Item {
    id: root
    width: 600
    height: 56
    property string methodName: "MRM_Standard_2026"
    property string totalTimeLabel: "30"
    property string bStart: "5"
    property string bEnd: "95"
    property string flowLabel: "0.3"
    property color backgroundColor: "#2a2a2a"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    property color accentColor: "#206DB1"
    property color borderColor: "#3a3a3a"

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        border.width: 1
        border.color: root.borderColor
        radius: 4
        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            Text {
                text: root.methodName
                color: root.textColor
                font.weight: Font.Medium
                font.pixelSize: 13
            }
            Rectangle {
                Layout.preferredWidth: 100
                Layout.preferredHeight: 8
                radius: 2
                color: "#1a1a1a"
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.accentColor }
                    GradientStop { position: 1.0; color: "#2A7BC4" }
                }
            }
            Column {
                Text { text: "时长 " + totalTimeLabel + " min"; color: secondaryTextColor; font.pixelSize: 10 }
                Text { text: "B%: " + bStart + " → " + bEnd; color: textColor; font.pixelSize: 11 }
            }
            Text {
                text: "流速 " + flowLabel + " mL/min"
                color: textColor
                font.pixelSize: 11
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }
}
