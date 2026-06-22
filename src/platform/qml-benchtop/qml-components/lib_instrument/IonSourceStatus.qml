import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

Item {
    id: root
    
    property bool ionSourceOn: false
    property real temperature: 200
    property real voltage: 3500
    property string sourceType: "ESI"
    property color backgroundColor: "#2d2d2d"
    property color normalColor: "#28A745"
    property color warningColor: "#FFC107"
    property color errorColor: "#DC3545"
    property color staticLabelColor: "#ffffff"
    
    width: 300
    height: 250
    
    Card {
        anchors.fill: parent
        title: "离子源状态"
        backgroundColor: root.backgroundColor
        
        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
            
            // 离子源开关状态
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 12
                
                Text {
                    text: "离子源:"
                    font.pixelSize: 14
                    color: root.staticLabelColor
                    width: 80
                }
                
                Text {
                    text: root.ionSourceOn ? "开启" : "关闭"
                    font.pixelSize: 14
                    color: root.ionSourceOn ? root.normalColor : root.errorColor
                    font.weight: Font.Medium
                }
            }
            
            // 离子源类型
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 12
                
                Text {
                    text: "类型:"
                    font.pixelSize: 14
                    color: root.staticLabelColor
                    width: 80
                }
                
                Text {
                    text: root.sourceType
                    font.pixelSize: 14
                    color: root.staticLabelColor
                }
            }
            
            // 温度
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 12
                
                Text {
                    text: "温度:"
                    font.pixelSize: 14
                    color: root.staticLabelColor
                    width: 80
                }
                
                Text {
                    text: root.temperature + " °C"
                    font.pixelSize: 14
                    color: getTemperatureColor()
                }
            }
            
            // 电压
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 12
                
                Text {
                    text: "电压:"
                    font.pixelSize: 14
                    color: root.staticLabelColor
                    width: 80
                }
                
                Text {
                    text: root.voltage + " V"
                    font.pixelSize: 14
                    color: getVoltageColor()
                }
            }
            
            // 状态指示
            Rectangle {
                width: parent.width
                height: 8
                color: "#404040"
                radius: 4
                
                Rectangle {
                    width: parent.width * getStatusPercentage()
                    height: parent.height
                    color: getOverallStatusColor()
                    radius: 4
                }
            }
        }
    }
    
    function getTemperatureColor() {
        if (root.temperature > 300) {
            return root.errorColor
        } else if (root.temperature > 250) {
            return root.warningColor
        } else {
            return root.normalColor
        }
    }
    
    function getVoltageColor() {
        if (root.voltage > 4000 || root.voltage < 3000) {
            return root.errorColor
        } else {
            return root.normalColor
        }
    }
    
    function getStatusPercentage() {
        let status = 0
        if (root.ionSourceOn) {
            status += 50
        }
        if (getTemperatureColor() === root.normalColor) {
            status += 25
        }
        if (getVoltageColor() === root.normalColor) {
            status += 25
        }
        return status / 100
    }
    
    function getOverallStatusColor() {
        if (!root.ionSourceOn) {
            return root.errorColor
        } else if (getTemperatureColor() === root.errorColor || getVoltageColor() === root.errorColor) {
            return root.errorColor
        } else if (getTemperatureColor() === root.warningColor || getVoltageColor() === root.warningColor) {
            return root.warningColor
        } else {
            return root.normalColor
        }
    }
}