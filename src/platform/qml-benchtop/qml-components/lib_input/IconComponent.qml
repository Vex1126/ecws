import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property string iconName: ""
    property int iconSize: 24
    property color iconColor: "#ffffff"
    property bool enabled: true
    
    width: iconSize
    height: iconSize
    
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        
        Text {
            id: iconText
            anchors.centerIn: parent
            text: root.iconName
            font.pixelSize: root.iconSize
            color: root.enabled ? root.iconColor : "#808080"
            font.family: "Material Icons"
        }
    }
}