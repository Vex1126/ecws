import QtQuick 2.15
import QtQuick.Layouts 1.15

// Figma: SplitPane
RowLayout {
    id: root
    implicitWidth: 300
    implicitHeight: 120
    spacing: 0

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: "#3a3a3a"
    }
    Rectangle { width: 2; height: parent.height; color: "#5a5a5a" }
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: "#2a2a2a"
    }
}
