import QtQuick
import QtQuick.Controls
import qtbase
import QmlBenchtop 1.0

FigmaButton {
    id: root

    property string tone: "normal" // normal | secondary | danger

    implicitHeight: 32
    padding: Theme.spacingS
    font.pixelSize: Theme.fontSizeSmall

    background: Rectangle {
        radius: Theme.radiusSmall
        border.width: root.tone === "secondary" ? 1 : 0
        border.color: root.tone === "secondary" ? "#d0e4ff" : "transparent"
        color: {
            if (!root.enabled)
                return "#d9d9d9"
            if (root.tone === "danger")
                return root.down ? "#b71c1c" : "#d32f2f"
            if (root.tone === "secondary")
                return root.down ? "#e3f0ff" : "#eef7ff"
            return root.down ? "#145a8c" : "#1a6fb3"
        }
    }

    contentItem: Label {
        text: root.text
        font.pixelSize: root.font.pixelSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: {
            if (!root.enabled)
                return "#f5f5f5"
            return root.tone === "secondary" ? "#1a5a8e" : "#ffffff"
        }
    }
}
