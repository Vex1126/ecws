import QtQuick 2.15
import QtQuick.Controls 2.15

// 只读审计/操作记录表；与 TableView 同色系
Item {
    id: root
    width: 600
    height: 280
    property var headers: ["时间", "用户", "操作", "详情"]
    // 勿用 data 作属性名（与 Item 默认子项机制易混）
    property var logRows: [
        ["2026-04-24 09:12:03", "操作员A", "保存方法", "MRM_01 v3"],
        ["2026-04-24 08:55:11", "操作员A", "启动序列", "批#12"],
        ["2026-04-24 08:30:00", "admin", "登录", "本机"]
    ]
    property string filter: ""
    property var _filtered: []
    property color backgroundColor: "#2a2a2a"
    property color headerColor: "#3a3a3a"
    property color rowColor: "#1e2433"
    property color alternateRowColor: "#151a24"
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"

    function _rowMatch(r) {
        if (!filter || filter.trim() === "") return true
        var s = filter.toLowerCase()
        for (var k = 0; k < r.length; k++) {
            if (String(r[k]).toLowerCase().indexOf(s) >= 0) return true
        }
        return false
    }
    function _rebuild() {
        if (!logRows) { _filtered = []; return; }
        var o = []
        for (var i = 0; i < logRows.length; i++) {
            if (_rowMatch(logRows[i])) o.push(logRows[i])
        }
        _filtered = o
    }
    onLogRowsChanged: _rebuild()
    onFilterChanged: _rebuild()
    Component.onCompleted: _rebuild()

    Column {
        anchors.fill: parent
        TextField {
            id: qf
            width: parent.width
            height: 32
            placeholderText: "筛选（本地子串）…"
            color: root.textColor
            placeholderTextColor: root.secondaryTextColor
            onTextChanged: root.filter = text
            background: Rectangle { color: root.rowColor; border.color: root.headerColor; border.width: 1; radius: 3 }
        }
        Row {
            width: parent.width
            height: 32
            Repeater {
                model: root.headers
                Rectangle {
                    width: parent.width / 4
                    height: 32
                    color: root.headerColor
                    Text { anchors.centerIn: parent; text: modelData; color: root.textColor; font.pixelSize: 12 }
                }
            }
        }
        ListView {
            id: v
            width: parent.width
            height: parent.height - 32 - 32
            model: root._filtered
            clip: true
            delegate: Item {
                width: v.width
                height: 32
                property var r: modelData
                Rectangle {
                    anchors.fill: parent
                    color: index % 2 ? root.alternateRowColor : root.rowColor
                }
                Row {
                    anchors.fill: parent
                    Text { width: v.width / 4; text: r[0]; color: root.secondaryTextColor; font.pixelSize: 11; leftPadding: 4; verticalAlignment: Text.AlignVCenter }
                    Text { width: v.width / 4; text: r[1]; color: root.textColor; font.pixelSize: 11; leftPadding: 4; verticalAlignment: Text.AlignVCenter }
                    Text { width: v.width / 4; text: r[2]; color: root.textColor; font.pixelSize: 11; leftPadding: 4; verticalAlignment: Text.AlignVCenter }
                    Text { width: v.width / 4; text: r[3]; color: root.textColor; font.pixelSize: 11; leftPadding: 4; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
                }
            }
        }
    }
}
