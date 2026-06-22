import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

Item {
    id: root
    
    property var gradientSteps: [
        { time: 0, flow: 1.0, composition: 90 },
        { time: 5, flow: 1.0, composition: 90 },
        { time: 15, flow: 1.0, composition: 50 },
        { time: 20, flow: 1.0, composition: 10 },
        { time: 25, flow: 1.0, composition: 10 },
        { time: 26, flow: 1.0, composition: 90 },
        { time: 30, flow: 1.0, composition: 90 }
    ]
    property string title: "梯度程序"
    property color backgroundColor: "#2d2d2d"
    property color flowColor: "#0078d4"
    property color compositionColor: "#28A745"
    property color gridColor: "#404040"
    property color textColor: "#ffffff"
    // 横轴时长按步骤中最大 time 归一，避免写死 30 min
    readonly property real timeRangeMax: {
        var m = 0.001
        if (!gradientSteps || gradientSteps.length < 1)
            return 30
        for (var i = 0; i < gradientSteps.length; i++)
            m = Math.max(m, gradientSteps[i].time)
        return m
    }

    width: 600
    height: 400

    onGradientStepsChanged: canvas.requestPaint()
    
    Card {
        anchors.fill: parent
        title: root.title
        backgroundColor: root.backgroundColor
        
        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16
            
            // 梯度曲线图表（使用Canvas替代）
            Item {
                width: parent.width
                height: parent.height * 0.7
                
                Text {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "GradientProgram (QtCharts not installed)"
                    color: root.textColor
                    font.pixelSize: 14
                }
                
                Canvas {
                    id: canvas
                    anchors.fill: parent
                    anchors.topMargin: 30
                    
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var tmax = root.timeRangeMax
                        if (tmax <= 0) tmax = 0.001
                        
                        // 绘制网格
                        ctx.strokeStyle = root.gridColor
                        ctx.lineWidth = 0.5
                        for (var i = 0; i <= 10; i++) {
                            var y = (height / 10) * i
                            ctx.beginPath()
                            ctx.moveTo(0, y)
                            ctx.lineTo(width, y)
                            ctx.stroke()
                        }
                        for (var j = 0; j <= 10; j++) {
                            var x = (width / 10) * j
                            ctx.beginPath()
                            ctx.moveTo(x, 0)
                            ctx.lineTo(x, height)
                            ctx.stroke()
                        }
                        
                        // 绘制流速曲线
                        ctx.strokeStyle = root.flowColor
                        ctx.lineWidth = 2
                        ctx.beginPath()
                        for (var k = 0; k < root.gradientSteps.length; k++) {
                            var step = root.gradientSteps[k]
                            var x = (step.time / tmax) * width
                            var y = height - (step.flow * 0.2 * height)
                            if (k === 0) {
                                ctx.moveTo(x, y)
                            } else {
                                ctx.lineTo(x, y)
                            }
                        }
                        ctx.stroke()
                        
                        // 绘制有机相曲线
                        ctx.strokeStyle = root.compositionColor
                        ctx.lineWidth = 2
                        ctx.beginPath()
                        for (var l = 0; l < root.gradientSteps.length; l++) {
                            var step2 = root.gradientSteps[l]
                            var x2 = (step2.time / tmax) * width
                            var y2 = height - (step2.composition / 100 * height)
                            if (l === 0) {
                                ctx.moveTo(x2, y2)
                            } else {
                                ctx.lineTo(x2, y2)
                            }
                        }
                        ctx.stroke()
                    }
                }
            }
            
            // 梯度步骤列表
            ListView {
                id: stepsList
                width: parent.width
                height: parent.height * 0.3
                model: root.gradientSteps
                
                delegate: Row {
                    width: parent.width
                    height: 32
                    spacing: 12
                    
                    Text {
                        text: "时间: " + modelData.time + " min"
                        font.pixelSize: 12
                        color: root.textColor
                        width: 100
                    }
                    
                    Text {
                        text: "流速: " + modelData.flow + " mL/min"
                        font.pixelSize: 12
                        color: root.textColor
                        width: 120
                    }
                    
                    Text {
                        text: "有机相: " + modelData.composition + "%"
                        font.pixelSize: 12
                        color: root.textColor
                        width: 120
                    }
                }
            }
        }
    }
    
    // 初始化数据
    Component.onCompleted: {
        // 简单实现
    }
    
    function updateChartData() {
        // 简单实现
        canvas.requestPaint()
    }
}