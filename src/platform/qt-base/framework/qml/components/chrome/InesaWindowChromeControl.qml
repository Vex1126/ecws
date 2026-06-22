import QtQuick
import QtQuick.Window
import qtbase

/**
 * 无边框 ApplicationWindow 右上角：最小化 / 最大化·还原 / 关闭。
 * 使用 SVG 线图标 + 圆角悬停底（关闭为红色悬停），与 Figma 系控件一致。
 */
Item {
    id: root
    width: 46
    height: 40

    property var host: null
    /// 0 = 最小化，1 = 最大化切换，2 = 关闭
    property int controlKind: 0

    readonly property bool hostMaximized: host && host.visibility === Window.Maximized
    readonly property bool isClose: controlKind === 2

    readonly property string svgIconName: {
        if (controlKind === 2)
            return "close"
        if (controlKind === 1)
            return hostMaximized ? "windowRestore" : "windowMaximize"
        return "windowMinimize"
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.isClose ? parent.width : 34
        height: root.isClose ? parent.height : 28
        radius: root.isClose ? 0 : Theme.radiusMedium
        color: {
            if (!chromeMouse.containsMouse && !chromeMouse.pressed)
                return "transparent"
            if (root.isClose)
                return "#E81123"
            return Theme.inesaHomeContentBg
        }
    }

    SVG {
        anchors.centerIn: parent
        width: 16
        height: 16
        iconName: root.svgIconName
        iconColor: root.isClose && chromeMouse.containsMouse ? "#ffffff" : Theme.textPrimary
    }

    MouseArea {
        id: chromeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!host)
                return
            if (controlKind === 0) {
                host.showMinimized()
                return
            }
            if (controlKind === 1) {
                if (host.visibility === Window.Maximized)
                    host.showNormal()
                else
                    host.showMaximized()
                return
            }
            host.close()
        }
    }
}
