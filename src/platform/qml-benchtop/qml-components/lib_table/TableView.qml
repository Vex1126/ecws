import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    
    property var headers: []
    // 勿用名 data：与 Item 的默认 data 冲突（Qt6 报 duplicate binding）
    property var rows: []
    property color backgroundColor: "#2d2d2d"
    property color headerColor: "#3a3a3a"
    property color rowColor: "#3a3a3a"
    property color alternateRowColor: "#404040"
    property color textColor: "#ffffff"
    
    width: 600
    height: 400
    
    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        
        Column {
            anchors.fill: parent
            
            // Header row
            Row {
                id: headerRow
                width: parent.width
                height: 40
                
                Repeater {
                    model: root.headers
                    
                    Rectangle {
                        width: parent.width / root.headers.length
                        height: parent.height
                        color: root.headerColor
                        
                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: root.textColor
                        }
                    }
                }
            }
            
            // Data rows
            ListView {
                id: dataList
                width: parent.width
                height: parent.height - headerRow.height
                model: root.rows
                
                delegate: Item {
                    width: dataList.width
                    height: 36
                    
                    Rectangle {
                        anchors.fill: parent
                        z: 0
                        color: index % 2 === 0 ? root.rowColor : root.alternateRowColor
                    }
                    Row {
                        id: dataRow
                        z: 1
                        width: parent.width
                        height: parent.height
                        Repeater {
                            model: modelData
                            Rectangle {
                                width: dataRow.width / root.headers.length
                                height: dataRow.height
                                color: "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.pixelSize: 14
                                    color: root.textColor
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}