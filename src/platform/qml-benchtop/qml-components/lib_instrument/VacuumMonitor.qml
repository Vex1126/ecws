import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

Item {
    id: root
    
    property real vacuumValue: 1e-6
    property real threshold: 1e-5
    property string label: "真空度"
    property color backgroundColor: "#2d2d2d"
    property color normalColor: "#28A745"
    property color warningColor: "#FFC107"
    property color errorColor: "#DC3545"
    property color standardTextColor: "#ffffff"
    property color mutedTextColor: "#cccccc"
    
    width: 300
    height: 200
    
    Card {
        anchors.fill: parent
        title: root.label
        backgroundColor: root.backgroundColor
        
        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16
            
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                
                Text {
                    text: "真空度:"
                    font.pixelSize: 16
                    color: root.standardTextColor
                }
                
                Text {
                    id: vacuumText
                    text: root.vacuumValue.toExponential(2)
                    font.pixelSize: 20
                    font.weight: Font.Bold
                    color: getStatusColor()
                }
                
                Text {
                    text: "Torr"
                    font.pixelSize: 14
                    color: root.mutedTextColor
                    verticalAlignment: Text.AlignVCenter
                }
            }
            
            // 真空度状态指示
            Rectangle {
                width: parent.width
                height: 12
                color: "#404040"
                radius: 6
                
                Rectangle {
                    id: statusBar
                    width: parent.width * getStatusPercentage()
                    height: parent.height
                    color: getStatusColor()
                    radius: 6
                }
            }
            
            // 状态文本
            Text {
                id: statusText
                text: getStatusText()
                font.pixelSize: 14
                color: getStatusColor()
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
    
    function getStatusColor() {
        if (root.vacuumValue < root.threshold) {
            return root.normalColor
        } else if (root.vacuumValue < root.threshold * 10) {
            return root.warningColor
        } else {
            return root.errorColor
        }
    }
    
    function getStatusPercentage() {
        // 计算真空度状态百分比（0-100%）
        let min = 1e-9
        let max = 1e-3
        let value = Math.log10(root.vacuumValue)
        let minLog = Math.log10(min)
        let maxLog = Math.log10(max)
        let percentage = (value - minLog) / (maxLog - minLog) * 100
        return Math.max(0, Math.min(100, 100 - percentage))
    }
    
    function getStatusText() {
        if (root.vacuumValue < root.threshold) {
            return "真空度正常"
        } else if (root.vacuumValue < root.threshold * 10) {
            return "真空度警告"
        } else {
            return "真空度异常"
        }
    }
}