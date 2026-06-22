import QtQuick 2.15
import QtQuick.Controls 2.15

// 面包屑：segments 为字符串数组，最后一项弱化；点击发出 segmentClicked(index)
Row {
    id: root
    spacing: 0
    property var segments: ["首页", "方法", "编辑"]
    property color textColor: "#ffffff"
    property color inactiveColor: "#9aa3b5"
    property string separator: " / "

    signal segmentClicked(int index)

    Repeater {
        model: root.segments ? root.segments.length : 0
        Row {
            spacing: 0
            Text {
                visible: index > 0
                text: root.separator
                color: root.inactiveColor
                font.pixelSize: 13
            }
            Text {
                text: root.segments[index]
                color: index === root.segments.length - 1 ? root.inactiveColor : root.textColor
                font.pixelSize: 13
                font.underline: index < root.segments.length - 1
                MouseArea {
                    anchors.fill: parent
                    enabled: index < root.segments.length - 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.segmentClicked(index)
                }
            }
        }
    }
}
