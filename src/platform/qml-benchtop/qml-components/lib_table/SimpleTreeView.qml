import QtQuick 2.15
import QtQuick.Controls 2.15

// 两层树：每节点 { title, open, children: [ { title } ] }
Flickable {
    id: root
    width: 280
    height: 200
    clip: true
    contentWidth: col.width
    contentHeight: col.height

    property var tree: [
        { "title": "方法", "open": true, "children": [ { "title": "MRM" }, { "title": "全扫描" } ] },
        { "title": "维护", "open": false, "children": [ { "title": "调谐" } ] }
    ]
    property color textColor: "#ffffff"
    property color secondaryTextColor: "#9aa3b5"
    signal leafClicked(int topIndex, int childIndex)

    Column {
        id: col
        width: root.width
        spacing: 2

        Repeater {
            id: topRep
            model: root.tree

            Column {
                id: br
                width: parent.width
                spacing: 0
                property int topIndex: index
                property var node: modelData

                Item {
                    width: br.width
                    height: 28

                    Row {
                        id: topRow
                        anchors.fill: parent
                        spacing: 4

                        Text {
                            text: br.node.open ? "▾" : "▸"
                            color: root.secondaryTextColor
                            width: 18
                            height: topRow.height
                            verticalAlignment: Text.AlignVCenter
                        }
                        Text {
                            text: br.node.title
                            color: root.textColor
                            font.pixelSize: 14
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: br.node.open = !br.node.open
                    }
                }

                Repeater {
                    model: br.node.children ? br.node.children : []
                    Text {
                        id: leafTxt
                        visible: br.node.open
                        text: "    ·  " + modelData.title
                        color: root.secondaryTextColor
                        font.pixelSize: 13
                        width: br.width
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.leafClicked(br.topIndex, index)
                        }
                    }
                }
            }
        }
    }
}
