import QtQuick 2.15
import QtQuick.Controls 2.15

// 孔板网格 + 状态色；currentWell 高亮
Item {
    id: root
    width: 360
    height: 160
    property int columns: 6
    property int rows: 4
    property var wellStates: [1,1,1,0,0,0,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property int currentWell: 3
    property color cellEmpty: "#3a3a3a"
    property color cellWait: "#206DB1"
    property color cellOk: "#28A745"
    property color cellErr: "#DC3545"
    property color textColor: "#ffffff"
    property color borderColor: "#3d4a60"
    signal wellClicked(int index)
    property real _cw: (width - (columns - 1) * 2) / columns
    property real _ch: (height - (rows - 1) * 2) / rows

    function cAt(i) {
        var s = (wellStates && i < wellStates.length) ? wellStates[i] : 0
        if (s === 1) return cellWait
        if (s === 2) return cellOk
        if (s === 3) return cellErr
        return cellEmpty
    }

    Grid {
        anchors.fill: parent
        columns: root.columns
        rowSpacing: 2
        columnSpacing: 2
        Repeater {
            model: root.columns * root.rows
            MouseArea {
                width: root._cw
                height: root._ch
                onClicked: root.wellClicked(index)
                Rectangle {
                    anchors.fill: parent
                    color: root.cAt(index)
                    border.width: index === root.currentWell ? 2 : 1
                    border.color: index === root.currentWell ? root.textColor : root.borderColor
                }
            }
        }
    }
}
