import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// 页头：左标题/副标题，右侧放操作区（由 default 子项提供）
Item {
    id: root
    implicitWidth: 400
    implicitHeight: Math.max(48, titleCol.implicitHeight)

    property string title: ""
    property string subtitle: ""
    property color titleColor: "#ffffff"
    property color subtitleColor: "#9aa3b5"

    default property alias actionContent: actionsRow.children

    RowLayout {
        anchors.fill: parent
        spacing: 16

        Column {
            id: titleCol
            Layout.fillWidth: true
            spacing: 2
            Text {
                visible: root.title.length > 0
                text: root.title
                color: root.titleColor
                font.pixelSize: 18
                font.weight: Font.Medium
            }
            Text {
                visible: root.subtitle.length > 0
                text: root.subtitle
                color: root.subtitleColor
                font.pixelSize: 13
            }
        }

        Row {
            id: actionsRow
            spacing: 8
        }
    }
}
