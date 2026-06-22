import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property string title: ""
    property color backgroundColor: "#3a3a3a"
    property color borderColor: "#505050"
    property color titleColor: "#ffffff"
    
    width: 400
    height: 300
    
    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        border.color: root.borderColor
        border.width: 1
        radius: 4
        
        Column {
            anchors.fill: parent
            
            // 标题栏
            Rectangle {
                width: parent.width
                height: 32
                color: "#404040"
                
                Text {
                    anchors.centerIn: parent
                    text: root.title
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: root.titleColor
                }
            }
            
            // 内容区域
            Item {
                id: contentArea
                width: parent.width
                height: parent.height - 32
                
                // 内容区域，由外部填充
                default property alias content: contentArea.children
            }
        }
    }
}