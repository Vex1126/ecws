import QtQuick
import QtQuick.Controls
import qtbase
import ec.PrimaryUI 1.0

/**
 * INESA 风格加载指示器：蓝色弧线 + 可选说明文字。
 */
Item {
    id: root

    property bool running: true
    property int diameter: 36
    property int lineWidth: 3
    property color accentColor: Theme.inesaPrimaryBlue
    property color trackColor: Theme.borderColor
    property string label: ""
    property int labelSpacing: 12

    implicitWidth: labelItem.visible ? Math.max(diameter, labelItem.implicitWidth) : diameter
    implicitHeight: diameter + (labelItem.visible ? labelSpacing + labelItem.implicitHeight : 0)

    Item {
        id: ringHost
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.diameter
        height: root.diameter

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = root.trackColor
                ctx.lineWidth = root.lineWidth
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2 - root.lineWidth, 0, 2 * Math.PI)
                ctx.stroke()
            }
        }

        Canvas {
            anchors.fill: parent
            rotation: -90
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = root.accentColor
                ctx.lineWidth = root.lineWidth
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2 - root.lineWidth, 0, Math.PI * 0.75)
                ctx.stroke()
            }
        }

        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 850
            loops: Animation.Infinite
            running: root.running && root.visible
        }
    }

    Label {
        id: labelItem
        anchors.top: ringHost.bottom
        anchors.topMargin: root.labelSpacing
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.label
        visible: text.length > 0
        color: Theme.textSecondary
        font.pixelSize: 13
    }
}
