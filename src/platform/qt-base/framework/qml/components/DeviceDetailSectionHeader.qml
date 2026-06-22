import QtQuick
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    property string title: ""
    property bool isSub: false

    Layout.fillWidth: true
    Layout.preferredHeight: isSub ? 32 : 36
    Layout.leftMargin: 16
    Layout.rightMargin: 16
    color: isSub ? "#E8E8E8" : "#F0F0F0"
    border.color: "#E8E8E8"
    border.width: 1

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 12
        text: title
        font.pixelSize: isSub ? Theme.fontSizeCaption : Theme.fontSizeSmall
        font.bold: true
        color: Theme.textPrimary
    }
}
