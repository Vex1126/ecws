import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root

    property color backgroundColor: "#3a3a3a"

    width: 400
    height: 300

    // Qt 6：不能将 alias 目标设为 `...data`（含 contentItem.data）；用内部 Item 的 children
    default property alias content: scrollContentHost.children

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor

        ScrollView {
            id: scrollView
            anchors.fill: parent
            clip: true

            Item {
                id: scrollContentHost
                width: scrollView.availableWidth
                height: childrenRect.height
                onChildrenRectChanged: height = childrenRect.height
            }
        }
    }
}
