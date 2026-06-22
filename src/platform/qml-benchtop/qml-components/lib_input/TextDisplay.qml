import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property string text: ""
    property string label: ""
    property color textColor: "#ffffff"
    property color labelColor: "#cccccc"
    property int textSize: 16
    property int labelSize: 14
    property bool bold: false
    
    width: 200
    height: 60
    
    Column {
        anchors.fill: parent
        spacing: 4
        
        Text {
            id: labelText
            text: root.label
            visible: root.label !== ""
            font.pixelSize: root.labelSize
            color: root.labelColor
        }
        
        Text {
            id: contentText
            text: root.text
            font.pixelSize: root.textSize
            color: root.textColor
            font.bold: root.bold
            elide: Text.ElideRight
            width: parent.width
        }
    }
}