import QtQuick 2.15
import QtQuick.Controls 2.15

// 带标签的下拉选择；避免与 QtQuick.Controls.ComboBox 文件同名
Item {
    id: root

    property var model: []
    property int currentIndex: -1
    property string label: ""
    property color backgroundColor: "#3a3a3a"
    property color textColor: "#ffffff"
    property color borderColor: "#505050"
    property bool enabled: true
    // 用户从弹出层选定一项时发出（与程序化改 currentIndex 区分可用业务侧防抖）
    signal activated(int index)

    width: 200
    height: 60

    Column {
        anchors.fill: parent
        spacing: 8

        Text {
            id: labelText
            text: root.label
            visible: root.label !== ""
            font.pixelSize: 14
            color: "#cccccc"
        }

        ComboBox {
            id: innerBox
            width: parent.width
            height: 36
            model: root.model
            currentIndex: root.currentIndex
            enabled: root.enabled

            background: Rectangle {
                color: root.backgroundColor
                border.color: root.enabled ? root.borderColor : "#404040"
                border.width: 1
                radius: 4
            }

            contentItem: Text {
                text: innerBox.displayText
                color: root.textColor
                font.pixelSize: 14
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8
                rightPadding: innerBox.indicator.width + 8
            }

            indicator: Text {
                text: "▼"
                width: 16
                font.pixelSize: 8
                color: root.textColor
            }

            popup: Popup {
                y: innerBox.height
                width: innerBox.width
                implicitHeight: contentItem.implicitHeight
                padding: 1

                contentItem: ListView {
                    model: innerBox.model
                    currentIndex: innerBox.highlightedIndex
                    clip: true

                    delegate: ItemDelegate {
                        width: parent.width
                        text: (typeof modelData === "string") ? modelData : String(modelData)
                        font.pixelSize: 14
                        background: Rectangle {
                            color: ListView.isCurrentItem ? "#0078d4" : "#3a3a3a"
                        }
                    }
                }
            }

            onCurrentIndexChanged: {
                root.currentIndex = currentIndex
            }
            onActivated: function (index) {
                root.activated(index)
            }
        }
    }

    onCurrentIndexChanged: {
        if (innerBox) {
            innerBox.currentIndex = currentIndex
        }
    }
}
