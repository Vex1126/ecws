import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// Figma: Toolbar
ToolBar {
    id: root
    width: 400
    RowLayout {
        anchors.fill: parent
        spacing: 8
        ToolButton { text: "\u25B6" }
        ToolButton { text: "\u25A0" }
        ToolButton { text: "\u25CF" }
    }
}
