import QtQuick
import QtQuick.Controls

Rectangle {
    property alias text: toastLabel.text

    visible: text.length > 0
    width: toastLabel.implicitWidth + DpMetrics.toastHorizontalPad
    height: DpMetrics.toastHeight
    radius: DpMetrics.radiusLg
    color: DpTheme.toastBg
    z: 10

    Label {
        id: toastLabel
        anchors.centerIn: parent
        color: DpTheme.white
        font.pixelSize: DpTypography.body
    }
}
