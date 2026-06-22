import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

FigmaComboBox {
    id: control

    implicitHeight: 40
    height: implicitHeight

    font.pixelSize: Theme.fontSizeSmall

    contentItem: Text {
        leftPadding: 12
        rightPadding: 28
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: control.displayText
        font: control.font
        color: Theme.inputTextColor
    }

    background: Rectangle {
        implicitHeight: control.implicitHeight
        radius: Theme.radiusSmall
        color: Theme.surfaceColor
        border.color: (control.activeFocus || control.down) ? Theme.primaryColor : "#c0c0c0"
        border.width: (control.activeFocus || control.down) ? 2 : 1

        RowLayout {
            anchors.fill: parent
            anchors.margins: 0

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.preferredWidth: 28
                Layout.fillHeight: true
                color: "transparent"

                Canvas {
                    anchors.centerIn: parent
                    width: 10
                    height: 6
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.beginPath()
                        ctx.moveTo(0, 0)
                        ctx.lineTo(width, 0)
                        ctx.lineTo(width / 2, height)
                        ctx.closePath()
                        ctx.fillStyle = Theme.textSecondary
                        ctx.fill()
                    }
                }
            }
        }
    }
}
