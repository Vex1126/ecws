import QtQuick 2.15
import "../lib_nav"

// Figma: StatusBadge（映射至 Badge）
Item {
    id: root
    width: 120
    height: 40

    Row {
        anchors.centerIn: parent
        spacing: 8
        Badge { text: "OK"; variant: "success" }
        Badge { text: "WARN"; variant: "warning" }
        Badge { text: "ERR"; variant: "error" }
    }
}
