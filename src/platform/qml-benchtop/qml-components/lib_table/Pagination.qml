import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property int pageCount: 1
    property int currentPage: 1
    property color backgroundColor: "#2d2d2d"
    property color buttonColor: "#3a3a3a"
    property color selectedColor: "#0078d4"
    property color textColor: "#ffffff"
    property color disabledButtonColor: "#404040"
    
    width: 400
    height: 40
    
    Row {
        anchors.centerIn: parent
        spacing: 8
        
        Button {
            id: prevButton
            text: "<"
            enabled: root.currentPage > 1
            
            background: Rectangle {
                color: prevButton.enabled ? root.buttonColor : root.disabledButtonColor
                radius: 4
            }
            
            contentItem: Text {
                text: prevButton.text
                color: root.textColor
                font.pixelSize: 14
            }
            
            onClicked: {
                if (root.currentPage > 1) {
                    root.currentPage--
                }
            }
        }
        
        Repeater {
            model: root.pageCount
            
            Button {
                id: pageButton
                text: index + 1
                enabled: true
                
                background: Rectangle {
                    color: (index + 1) === root.currentPage ? root.selectedColor : root.buttonColor
                    radius: 4
                }
                
                contentItem: Text {
                    text: pageButton.text
                    color: root.textColor
                    font.pixelSize: 14
                }
                
                onClicked: {
                    root.currentPage = index + 1
                }
            }
        }
        
        Button {
            id: nextButton
            text: ">"
            enabled: root.currentPage < root.pageCount
            
            background: Rectangle {
                color: nextButton.enabled ? root.buttonColor : root.disabledButtonColor
                radius: 4
            }
            
            contentItem: Text {
                text: nextButton.text
                color: root.textColor
                font.pixelSize: 14
            }
            
            onClicked: {
                if (root.currentPage < root.pageCount) {
                    root.currentPage++
                }
            }
        }
    }
}