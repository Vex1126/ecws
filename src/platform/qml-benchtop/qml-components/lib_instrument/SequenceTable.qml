import QtQuick 2.15
import QtQuick.Controls 2.15

// 进样 / 序列表；行状态 + 错误列
Item {
    id: root
    width: 640
    height: 280
    property var headers: ["#", "样品", "瓶位", "方法", "状态", "错误"]
    property var rows: [
        { vial: "A1", name: "标样-1", method: "MRM_01", status: "ok", err: "" },
        { vial: "A2", name: "样-2", method: "MRM_01", status: "running", err: "" },
        { vial: "A3", name: "样-3", method: "MRM_02", status: "error", err: "进样超压" }
    ]
    property int currentRow: 1
    property color backgroundColor: "#2a2a2a"
    property color headerColor: "#3a3a3a"
    property color textColor: "#ffffff"
    property color rowColor: "#1e2433"
    property color alternateRowColor: "#151a24"
    property color successColor: "#28A745"
    property color warnColor: "#FFC107"
    property color errColor: "#DC3545"
    property color curColor: "#206DB1"
    signal rowClicked(int index)

    function _statusText(s) {
        if (s === "ok") return "完成"
        if (s === "running") return "运行中"
        if (s === "error") return "失败"
        if (s === "wait") return "待运行"
        return s
    }
    function _statusColor(s) {
        if (s === "ok") return successColor
        if (s === "running") return warnColor
        if (s === "error") return errColor
        return textColor
    }

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
        border.color: root.headerColor
        radius: 4
        Column {
            anchors.fill: parent
            Row {
                width: parent.width
                height: 32
                Repeater {
                    model: root.headers
                    Rectangle {
                        width: parent.width / 6
                        height: 32
                        color: root.headerColor
                        Text { anchors.centerIn: parent; text: modelData; color: root.textColor; font.pixelSize: 12 }
                    }
                }
            }
            ListView {
                id: slv
                width: parent.width
                height: parent.height - 32
                model: root.rows
                delegate: MouseArea {
                    width: slv.width
                    height: 36
                    onClicked: { root.currentRow = index; root.rowClicked(index) }
                    property var r: modelData
                    Rectangle {
                        anchors.fill: parent
                        color: index === root.currentRow ? root.curColor : (index % 2 ? root.alternateRowColor : root.rowColor)
                        opacity: index === root.currentRow ? 0.25 : 1
                    }
                    Row {
                        anchors.fill: parent
                        Text { width: slv.width / 6; text: (index + 1).toString(); color: root.textColor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: 12 }
                        Text { width: slv.width / 6; text: r.name; color: root.textColor; clip: true; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
                        Text { width: slv.width / 6; text: r.vial; color: root.textColor; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
                        Text { width: slv.width / 6; text: r.method; color: root.textColor; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
                        Text { width: slv.width / 6; text: root._statusText(r.status); color: root._statusColor(r.status); font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
                        Text { width: slv.width / 6; text: r.err; color: r.err ? root.errColor : root.textColor; font.pixelSize: 11; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
                    }
                }
            }
        }
    }
}
