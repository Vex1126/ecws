import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

Popup {
    id: tooltip
    modal: false
    focus: false
    closePolicy: Popup.NoAutoClose
    padding: 0
    margins: 0
    background: null

    property string tipText: ""
    property Item targetItem: null

    visible: tipText !== "" && targetItem !== null

    x: targetItem ? targetItem.mapToItem(null, targetItem.width, 0).x + 8 : 0
    y: targetItem ? targetItem.mapToItem(null, targetItem.width, targetItem.height / 2).y - tipContent.height / 2 : 0

    Row {
        id: tipContent
        spacing: 0

        Canvas {
            width: 8
            height: 12
            anchors.verticalCenter: parent.verticalCenter
            onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = "#FFFFFF"
                ctx.strokeStyle = "#E0E0E0"
                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.moveTo(8, 0)
                ctx.lineTo(8, 12)
                ctx.lineTo(0, 6)
                ctx.closePath()
                ctx.fill()
                ctx.stroke()
            }
        }

        Rectangle {
            id: tipBody
            width: tipLabel.implicitWidth + 16
            height: tipLabel.implicitHeight + 10
            radius: 4
            color: "#FFFFFF"
            border.color: "#E0E0E0"
            border.width: 1

            Rectangle {
                anchors.fill: parent
                anchors.margins: -2
                radius: 6
                color: "#000000"
                opacity: 0.08
                z: -1
            }

            Text {
                id: tipLabel
                anchors.centerIn: parent
                text: tooltip.tipText
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textPrimary
            }
        }
    }
}
