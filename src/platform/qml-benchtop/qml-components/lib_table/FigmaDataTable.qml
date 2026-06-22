import QtQuick 2.15

// Figma: DataTable（映射至项目内 TableView.qml；勿直接继承 TableView，避免与 Qt Quick 内置 TableView 同名冲突）
Item {
    id: root
    width: 400
    height: 200

    Loader {
        id: tableLoader
        anchors.fill: parent
        source: "TableView.qml"
        onLoaded: {
            if (!item) return
            item.anchors.fill = tableLoader
            item.headers = [qsTr("列A"), qsTr("列B"), qsTr("列C")]
            item.rows = [
                [ "1", "A1", "x" ],
                [ "2", "B1", "y" ],
                [ "3", "C1", "z" ]
            ]
        }
    }
}
