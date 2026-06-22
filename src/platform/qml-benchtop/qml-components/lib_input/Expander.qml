import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: root
    
    property string title: ""
    property bool expanded: false
    property color backgroundColor: "#3a3a3a"
    property color borderColor: "#505050"
    property color titleColor: "#ffffff"
    
    width: 400
    height: expanded ? 300 : 48
    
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
                height: 48
                color: "#404040"
                
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.expanded = !root.expanded
                    }
                }
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12
                    
                    Text {
                        text: root.title
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: root.titleColor
                        Layout.fillWidth: true
                    }
                    
                    Text {
                        text: root.expanded ? "▼" : "▶"
                        font.pixelSize: 12
                        color: root.titleColor
                    }
                }
            }
            
            // 内容区域
            Item {
                id: contentArea
                width: parent.width
                height: root.expanded ? parent.height - 48 : 0
                visible: root.expanded
                
                // 内容区域，由外部填充
                default property alias content: contentArea.children
            }
        }
    }
}