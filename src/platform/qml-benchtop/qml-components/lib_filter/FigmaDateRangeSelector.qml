import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_form"

// Figma: DateRangeSelector
Column {
    id: root
    width: 400
    spacing: 8

    Text {
        text: qsTr("日期范围")
        color: "#9aa3b5"
        font.pixelSize: 12
    }
    DateTimeField {
        width: parent.width
        label: qsTr("开始")
        text: "2026-04-01 00:00:00"
    }
    DateTimeField {
        width: parent.width
        label: qsTr("结束")
        text: "2026-04-27 23:59:59"
    }
}
