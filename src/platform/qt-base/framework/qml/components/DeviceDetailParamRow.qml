import QtQuick
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    property string paramName: ""
    property string paramValue: ""
    property int rowIndex: 0

    Layout.fillWidth: true
    Layout.preferredHeight: 36
    Layout.leftMargin: 16
    Layout.rightMargin: 16
    color: rowIndex % 2 === 0 ? "#FFFFFF" : "#FAFAFA"
    border.color: "#E8E8E8"
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        Text {
            text: paramName + ":"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textPrimary
            Layout.preferredWidth: 160
        }
        Text {
            text: paramValue || "-"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textSecondary
            Layout.fillWidth: true
        }
    }
}
