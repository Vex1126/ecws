import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 带清除的搜索框：单外框 + 透明输入区（Qt6 Rectangle.border 无分边 width）
Item {
    id: root
    width: 280
    implicitHeight: rowLayout.implicitHeight + 2

    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property color textColor: "#ffffff"
    property color fieldBackground: "#2a2a2a"
    property color fieldBorderColor: "#3a3a3a"
    property color clearButtonColor: "#9aa3b5"

    signal committed()

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: root.fieldBackground
        border.width: 1
        border.color: root.fieldBorderColor
        clip: true
    }

    RowLayout {
        id: rowLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        spacing: 0

        TextField {
            id: field
            Layout.fillWidth: true
            topPadding: 6
            bottomPadding: 6
            leftPadding: 8
            rightPadding: 4
            color: root.textColor
            background: Rectangle { color: "transparent" }
            Keys.onReturnPressed: root.committed()
            Keys.onEnterPressed: root.committed()
        }

        Button {
            id: clearBtn
            text: "×"
            visible: field.text.length > 0
            font.pixelSize: 16
            padding: 4
            onClicked: field.text = ""
            contentItem: Text {
                text: clearBtn.text
                color: root.clearButtonColor
                horizontalAlignment: Text.AlignHCenter
            }
            background: Item { }
        }
    }
}
