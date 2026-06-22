import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root

    visible: false

    property string message: ""
    property string type: "info" // info, warning, error, success
    property int duration: 3000 // 毫秒

    Timer {
        id: hideAfterTimer
        repeat: false
        onTriggered: root.visible = false
    }

    width: parent.width
    height: 48
    
    Rectangle {
        id: infoBar
        width: parent.width
        height: root.visible ? 48 : 0
        color: getBackgroundColor()
        visible: root.visible
        
        Row {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
            
            Text {
                text: getIcon()
                font.pixelSize: 16
                color: "#ffffff"
            }
            
            Text {
                text: root.message
                font.pixelSize: 14
                color: "#ffffff"
                wrapMode: Text.WordWrap
                width: parent.width - 80
            }
            
            MouseArea {
                width: 24
                height: 24
                
                Text {
                    anchors.centerIn: parent
                    text: "×"
                    font.pixelSize: 16
                    color: "#ffffff"
                }
                
                onClicked: {
                    root.visible = false
                }
            }
        }
    }
    
    function getBackgroundColor() {
        switch (root.type) {
        case "info":
            return "#0078d4"
        case "warning":
            return "#FFC107"
        case "error":
            return "#DC3545"
        case "success":
            return "#28A745"
        default:
            return "#0078d4"
        }
    }
    
    function getIcon() {
        switch (root.type) {
        case "info":
            return "ℹ"
        case "warning":
            return "⚠"
        case "error":
            return "✖"
        case "success":
            return "✓"
        default:
            return "ℹ"
        }
    }
    
    function show(message, type, duration) {
        root.message = message
        root.type = type || "info"
        root.duration = duration || 3000
        hideAfterTimer.stop()
        root.visible = true
        if (root.duration > 0) {
            hideAfterTimer.interval = root.duration
            hideAfterTimer.start()
        }
    }
    
    function hide() {
        root.visible = false
    }
}