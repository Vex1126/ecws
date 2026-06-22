import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property real value: 0
    property real minimum: 0
    property real maximum: 100
    property string label: ""
    property color backgroundColor: "#404040"
    property color progressColor: "#0078d4"
    property color textColor: "#ffffff"
    readonly property real _span: Math.max(1e-9, root.maximum - root.minimum)
    readonly property real _t: Math.min(1, Math.max(0, (root.value - root.minimum) / _span))
    
    width: 400
    height: 60
    
    Column {
        anchors.fill: parent
        spacing: 8
        
        Text {
            id: labelText
            text: root.label
            visible: root.label !== ""
            font.pixelSize: 14
            color: root.textColor
        }
        
        Row {
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 12
            
            // 进度条
            Rectangle {
                id: progressBar
                width: parent.width - 80
                height: 8
                color: root.backgroundColor
                radius: 4
                
                Rectangle {
                    id: progressFill
                    width: progressBar.width * root._t
                    height: parent.height
                    color: root.progressColor
                    radius: 4
                }
            }
            
            // 进度文本
            Text {
                id: progressText
                text: Math.round(root._t * 100) + "%"
                font.pixelSize: 14
                color: root.textColor
                width: 60
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}