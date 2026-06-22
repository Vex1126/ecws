import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 运行条：大状态 + 主操作 + 剩余时间
Item {
    id: root
    width: 600
    height: 64
    property string runState: "Idle"
    property string runStateText: "就绪"
    property string remainingText: "—:—"
    property string methodText: "MRM_01"
    property color backgroundColor: "#2a2a2a"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    property color primaryColor: "#206DB1"
    property color errorColor: "#DC3545"
    property color borderColor: "#3a3a3a"
    signal startClicked()
    signal stopClicked()
    signal pauseClicked()

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        border.color: root.borderColor
        border.width: 0
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        Text {
            text: root.runStateText
            color: root.runState === "Error" ? root.errorColor : root.textColor
            font.pixelSize: 18
            font.weight: Font.Bold
        }
        Column {
            Text { text: "剩余 " + root.remainingText; color: root.secondaryTextColor; font.pixelSize: 11 }
            Text { text: root.methodText; color: root.textColor; font.pixelSize: 10 }
        }
        Item { Layout.fillWidth: true; height: 1 }
        Button { text: "开始"; onClicked: root.startClicked() }
        Button { text: "暂停"; onClicked: root.pauseClicked() }
        Button { text: "停止"; onClicked: root.stopClicked() }
    }
}
