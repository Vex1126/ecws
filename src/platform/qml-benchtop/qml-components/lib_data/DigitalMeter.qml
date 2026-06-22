import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property real value: 0
    property real minimum: 0
    property real maximum: 100
    property string unit: ""
    property string label: ""
    property color backgroundColor: "#2d2d2d"
    property color valueColor: "#28A745"
    property color labelColor: "#cccccc"
    property color unitColor: "#999999"
    property color trackColor: "#404040"
    readonly property real _span: Math.max(1e-9, root.maximum - root.minimum)
    readonly property real _t: Math.min(1, Math.max(0, (root.value - root.minimum) / _span))
    
    width: 200
    height: 120
    
    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        radius: 8
        
        Column {
            anchors.fill: parent
            padding: 16
            spacing: 8
            
            Text {
                id: labelText
                text: root.label
                font.pixelSize: 14
                color: root.labelColor
                horizontalAlignment: Text.AlignHCenter
            }
            
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                
                Text {
                    id: valueText
                    text: root.value.toFixed(2)
                    font.pixelSize: 24
                    font.weight: Font.Bold
                    color: root.valueColor
                }
                
                Text {
                    id: unitText
                    text: root.unit
                    font.pixelSize: 14
                    color: root.unitColor
                    verticalAlignment: Text.AlignVCenter
                }
            }
            
            // Progress bar
            Rectangle {
                width: parent.width
                height: 8
                color: root.trackColor
                radius: 4
                
                Rectangle {
                    width: parent.width * root._t
                    height: parent.height
                    color: root.valueColor
                    radius: 4
                }
            }
        }
    }
}