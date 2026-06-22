import QtQuick 2.15
import QtQuick.Controls 2.15

// 峰 / 积分结果表；与谱图联动：selectedRow、signal rowActivated(int)
Item {
    id: root
    width: 560
    height: 260
    property var headers: ["RT(min)", "面积", "高度", "SN", "峰宽"]
    property var rows: [
        ["2.31", "1.2e6", "4.5e5", "120", "0.04"],
        ["3.88", "8.0e5", "2.1e5", "85", "0.05"],
        ["5.12", "2.1e5", "6.0e4", "40", "0.03"]
    ]
    property int selectedRow: 0
    property color backgroundColor: "#2a2a2a"
    property color headerColor: "#3a3a3a"
    property color rowColor: "#1e2433"
    property color alternateRowColor: "#151a24"
    property color textColor: "#ffffff"
    property color selectedColor: "#206DB1"
    signal rowActivated(int index)

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        border.color: root.headerColor
        border.width: 1
        radius: 4
        Column {
            anchors.fill: parent
            Row {
                id: hdr
                width: parent.width
                height: 32
                Repeater {
                    model: root.headers
                    Rectangle {
                        width: parent.width / root.headers.length
                        height: 32
                        color: root.headerColor
                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            color: root.textColor
                            font.pixelSize: 12
                        }
                    }
                }
            }
            ListView {
                id: lv
                width: parent.width
                height: parent.height - 32
                model: root.rows
                clip: true
                delegate: MouseArea {
                    width: lv.width
                    height: 32
                    property int rowIndex: index
                    onClicked: { root.selectedRow = index; root.rowActivated(index) }
                    Rectangle {
                        anchors.fill: parent
                        color: rowIndex === root.selectedRow ? (root.selectedColor + "33") : (rowIndex % 2 ? root.alternateRowColor : root.rowColor)
                    }
                    Row {
                        width: lv.width
                        height: 32
                        Repeater {
                            model: modelData
                            Rectangle {
                                width: lv.width / root.headers.length
                                height: 32
                                color: "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: root.textColor
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
