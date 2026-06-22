import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root

    // Item.visible 在 Qt6 为 FINAL
    visible: false

    property var menuItems: []
    // 菜单在覆盖层内的坐标（勿与 Item.x/y 混用，尤其 anchors.fill 时）
    property int menuX: 0
    property int menuY: 0
    property color backgroundColor: "#3a3a3a"
    property color textColor: "#ffffff"
    property color hoverColor: "#0078d4"
    
    width: parent.width
    height: parent.height
    
    // 背景遮罩
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        visible: root.visible
        
        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.visible = false
            }
        }
    }
    
    // 右键菜单
    Rectangle {
        id: contextMenu
        width: 180
        height: menuItems.length * 36
        x: root.menuX
        y: root.menuY
        color: root.backgroundColor
        border.color: "#404040"
        border.width: 1
        radius: 4
        visible: root.visible
        
        Column {
            anchors.fill: parent
            
            Repeater {
                model: root.menuItems
                
                Item {
                    width: parent.width
                    height: 36
                    
                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        
                        Rectangle {
                            anchors.fill: parent
                            color: mouseArea.containsMouse ? root.hoverColor : "transparent"
                        }
                        
                        Text {
                            anchors.centerIn: parent
                            text: modelData.text
                            font.pixelSize: 14
                            color: root.textColor
                        }
                        
                        onClicked: {
                            if (modelData.action) {
                                modelData.action()
                            }
                            root.visible = false
                        }
                    }
                }
            }
        }
    }
    
    // 显示右键菜单
    function show(x, y, items) {
        root.menuX = x
        root.menuY = y
        root.menuItems = items
        root.visible = true
    }
    
    // 隐藏右键菜单
    function hide() {
        root.visible = false
    }
}