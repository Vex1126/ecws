import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

Item {
    id: root
    
    property var statistics: {
        "total": 0,
        "average": 0,
        "variance": 0,
        "rSquared": 0
    }
    property string title: "数据统计"
    property color backgroundColor: "#2d2d2d"
    property color textColor: "#ffffff"
    property color valueColor: "#28A745"
    
    width: 400
    height: 300
    
    Card {
        anchors.fill: parent
        title: root.title
        backgroundColor: root.backgroundColor
        
        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16
            
            // 统计数据
            Grid {
                columns: 2
                rows: 2
                spacing: 16
                
                Repeater {
                    model: [
                        { "label": "总和", "value": root.statistics.total.toFixed(2), "unit": "" },
                        { "label": "平均值", "value": root.statistics.average.toFixed(2), "unit": "" },
                        { "label": "方差", "value": root.statistics.variance.toFixed(2), "unit": "" },
                        { "label": "R²拟合系数", "value": root.statistics.rSquared.toFixed(4), "unit": "" }
                    ]

                    Column {
                        width: 160
                        spacing: 8

                        Text {
                            text: modelData.label
                            font.pixelSize: 14
                            color: "#cccccc"
                        }

                        Row {
                            spacing: 4

                            Text {
                                text: modelData.value
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: root.valueColor
                            }

                            Text {
                                text: modelData.unit
                                font.pixelSize: 14
                                color: "#cccccc"
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }
            }
        }
    }
}