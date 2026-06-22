import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_form"

// Figma: DatePicker（项目内对 DateTimeField 的映射）
Column {
    id: root
    width: 260
    spacing: 4

    Text {
        text: qsTr("DatePicker")
        color: "#9aa3b5"
        font.pixelSize: 11
    }
    DateTimeField {
        width: parent.width
        label: qsTr("日期时间")
        placeholder: qsTr("YYYY-MM-DD HH:mm:ss")
    }
}
