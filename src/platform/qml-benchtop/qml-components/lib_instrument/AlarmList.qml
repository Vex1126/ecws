import QtQuick 2.15
import QtQuick.Controls 2.15

// 活动报警列表：级别色 + 确认（业务侧更新 model）
Item {
    id: root
    width: 400
    height: 200
    property var alarms: [
        { t: "10:32:01", text: "真空度偏高", level: "warn" },
        { t: "10:31:40", text: "进样量不足", level: "error" }
    ]
    property color textColor: "#ffffff"
    property color bgColor: "#1a1a1a"
    property color errColor: "#DC3545"
    property color warnColor: "#FFC107"
    property color infoColor: "#206DB1"
    signal acknowledged(int index)

    function lcol(l) {
        if (l === "error") return errColor
        if (l === "warn") return warnColor
        return infoColor
    }

    ListView {
        id: alv
        anchors.fill: parent
        model: root.alarms
        clip: true
        delegate: Rectangle {
            width: alv.width
            height: 40
            color: bgColor
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Text { text: modelData.t; color: root.textColor; font.pixelSize: 10; width: 56 }
                Rectangle { width: 3; height: 18; color: root.lcol(modelData.level); radius: 1; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: modelData.text
                    color: root.textColor
                    width: alv.width - 56 - 20 - 60
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                }
                Button { text: "确认"; onClicked: root.acknowledged(index) }
            }
        }
    }
}
