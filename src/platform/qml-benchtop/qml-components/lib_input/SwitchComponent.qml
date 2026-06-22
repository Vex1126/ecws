import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property bool checked: false
    property string label: ""
    property color labelTextColor: "#ffffff"
    property color activeColor: "#0078d4"
    property color inactiveColor: "#505050"
    
    width: 200
    height: 40
    
    Row {
        anchors.fill: parent
        spacing: 12
        
        Text {
            id: labelText
            text: root.label
            font.pixelSize: 14
            color: root.labelTextColor
            verticalAlignment: Text.AlignVCenter
        }
        
        Switch {
            id: switchControl
            checked: root.checked
            
            width: 50
            height: 24
            
            background: Rectangle {
                anchors.fill: parent
                color: switchControl.checked ? root.activeColor : root.inactiveColor
                radius: 12
            }
            
            contentItem: Rectangle {
                width: 20
                height: 20
                color: "#ffffff"
                radius: 10
                anchors.verticalCenter: parent.verticalCenter
                x: switchControl.checked ? parent.width - width - 2 : 2
            }
            
            onCheckedChanged: {
                root.checked = checked
            }
        }
    }
    
    onCheckedChanged: {
        if (switchControl) {
            switchControl.checked = checked
        }
    }
}