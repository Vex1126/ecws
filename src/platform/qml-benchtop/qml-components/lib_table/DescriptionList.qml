import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 标签 | 值 两列信息；rows: [ { label, value } ]
Column {
    id: root
    width: 360
    spacing: 6
    property var rows: [
        { "label": "仪器", "value": "LC-MS-01" },
        { "label": "方法", "value": "MRM_2024" }
    ]
    property color labelColor: "#9aa3b5"
    property color detailColor: "#ffffff"
    property color separatorColor: "#3a3a3a"

    Repeater {
        model: root.rows ? root.rows.length : 0
        RowLayout {
            width: parent.width
            Text {
                text: root.rows[index].label
                color: root.labelColor
                font.pixelSize: 12
                Layout.preferredWidth: 120
            }
            Text {
                text: root.rows[index].value
                color: root.detailColor
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
