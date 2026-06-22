import QtQuick 2.15
import QtQuick.Controls 2.15
import "../qml-components/lib_filter"
import "../qml-components/lib_nav"

Item {
    id: root
    
    property alias items: navigationView.items
    property alias currentIndex: navigationView.currentIndex
    signal itemClicked(int index)
    
    width: 240
    height: parent.height
    
    // 主题管理器
    ThemeManager {
        id: themeManager
    }
    
    Rectangle {
        anchors.fill: parent
        color: themeManager.backgroundColor
        
        Column {
            anchors.fill: parent
            
            // 标题
            Rectangle {
                width: parent.width
                height: 60
                color: themeManager.primaryColor
                
                Text {
                    anchors.centerIn: parent
                    text: "组件导航"
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: "#ffffff"
                }
            }
            
            // 导航列表
            NavigationView {
                id: navigationView
                width: parent.width
                height: parent.height - 60
                items: [
                    { icon: "📚", title: "全部组件" },
                    { icon: "📦", title: "基础核心组件" },
                    { icon: "⚡", title: "进阶功能组件" },
                    { icon: "🔬", title: "仪器专属组件" },
                    { icon: "🔧", title: "辅助优化组件" }
                ]
                backgroundColor: themeManager.backgroundColor
                itemColor: themeManager.surfaceColor
                selectedColor: themeManager.primaryColor
                textColor: themeManager.textColor
                
                onCurrentIndexChanged: {
                    root.itemClicked(currentIndex)
                }
            }
        }
    }
    
    // 更新主题
    function updateTheme() {
        navigationView.backgroundColor = themeManager.backgroundColor
        navigationView.itemColor = themeManager.surfaceColor
        navigationView.selectedColor = themeManager.primaryColor
        navigationView.textColor = themeManager.textColor
    }
}