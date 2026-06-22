import QtQuick 2.15
import QtQuick.Controls 2.15

// 高度随子内容变化，避免定高导致内容溢出、与下方组件重叠
Item {
    id: root

    property string title: ""
    property color backgroundColor: "#2a2a2a"
    property color borderColor: "#3a3a3a"
    property color titleColor: "#ffffff"
    property int borderWidth: 1
    property int radius: 8
    property int padding: 16
    property bool shadowEnabled: true

    width: 300
    height: implicitHeight
    clip: true
    implicitWidth: 300
    implicitHeight: bodyColumn.implicitHeight + 2 * root.padding

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        border.color: root.borderColor
        border.width: root.borderWidth
        radius: root.radius
    }

    Column {
        id: bodyColumn
        x: root.padding
        y: root.padding
        width: parent.width - 2 * root.padding
        spacing: 12

        Text {
            id: titleText
            width: parent.width
            text: root.title
            visible: root.title !== ""
            font.pixelSize: 16
            font.weight: Font.Medium
            color: root.titleColor
        }

        // 单块子内容时按首子 implicitHeight 定高，与 Loader.item.height 一致，避免纵向 0 高重叠
        Item {
            id: contentItem
            width: parent.width
            height: (children.length > 0) ? children[0].implicitHeight : 0

            default property alias content: contentItem.children
        }
    }
}
