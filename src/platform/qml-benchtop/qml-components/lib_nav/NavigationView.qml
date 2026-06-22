import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property var items: []
    property int currentIndex: 0
    property color backgroundColor: "#1a1a1a"
    property color itemColor: "#2a2a2a"
    property color selectedColor: "#206DB1"
    property color textColor: "#ffffff"
    // 浅色文档侧栏：未选中文本用 textColor，选中为白字
    property color selectedItemTextColor: "#ffffff"
    
    signal itemClicked(int index)
    
    width: 240
    height: 400
    
    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        
        ListView {
            id: navigationList
            anchors.fill: parent
            model: root.items
            delegate: Item {
                width: parent.width
                height: 48
                
                Rectangle {
                    anchors.fill: parent
                    color: index === root.currentIndex ? root.selectedColor : root.itemColor
                    
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.currentIndex = index
                            root.itemClicked(index)
                        }
                    }
                    
                    Row {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12
                        
                        Text {
                            text: modelData.icon
                            font.pixelSize: 16
                            color: index === root.currentIndex ? root.selectedItemTextColor : root.textColor
                        }
                        
                        Text {
                            text: modelData.title
                            font.pixelSize: 14
                            color: index === root.currentIndex ? root.selectedItemTextColor : root.textColor
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
        }
    }
}