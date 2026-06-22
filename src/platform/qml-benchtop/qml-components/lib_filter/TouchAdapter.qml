import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property bool touchEnabled: true
    property int touchRadius: 20
    property real scaleFactor: 1.0
    property real rotationAngle: 0
    property color backgroundColor: "#2d2d2d"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#cccccc"
    
    width: 400
    height: 300
    
    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        radius: 8
        
        Text {
            anchors.centerIn: parent
            text: "触控适配区域"
            font.pixelSize: 16
            color: root.textColor
        }
        
        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 16
            text: "触摸、缩放、旋转手势"
            font.pixelSize: 12
            color: root.secondaryTextColor
        }
    }
    
    // 触摸区域
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        
        onPressed: {
            if (root.touchEnabled) {
                console.log("Touch pressed at:", mouseX, mouseY)
            }
        }
        
        onReleased: {
            if (root.touchEnabled) {
                console.log("Touch released at:", mouseX, mouseY)
            }
        }
        
        onPositionChanged: {
            if (root.touchEnabled && pressed) {
                console.log("Touch moved to:", mouseX, mouseY)
            }
        }
    }
    
    // 手势识别
    PinchArea {
        anchors.fill: parent
        
        onPinchStarted: {
            if (root.touchEnabled) {
                console.log("Pinch started")
            }
        }
        
        onPinchUpdated: {
            if (root.touchEnabled) {
                root.scaleFactor *= pinch.scale
                root.rotationAngle += pinch.angle
                console.log("Pinch updated - Scale:", root.scaleFactor, "Rotation:", root.rotationAngle)
            }
        }
        
        onPinchFinished: {
            if (root.touchEnabled) {
                console.log("Pinch finished")
            }
        }
    }
    
    // 重置方法
    function resetTouch() {
        root.scaleFactor = 1.0
        root.rotationAngle = 0
    }
    
    // 启用/禁用触控
    function setTouchEnabled(enabled) {
        root.touchEnabled = enabled
    }
}