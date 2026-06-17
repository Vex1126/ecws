import QtQuick
import QtQuick.Window
import qtbase

/**
 * 蓝色顶栏上的窗口控制：最小化 / 最大化·还原 / 关闭。
 * 配合无边框 ApplicationWindow 与 EcTopNavbar 使用。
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
        radius: root.isClose ? 0 : 6
        color: {
            if (!chromeMouse.containsMouse && !chromeMouse.pressed)
                return "transparent"
            if (root.isClose)
                return "#E81123"
            return "#33FFFFFF"
        }
    }

    SVG {
        anchors.centerIn: parent
        width: 16
        height: 16
        iconName: root.svgIconName
        iconColor: root.isClose && chromeMouse.containsMouse ? "#FFFFFF" : "#FFFFFF"
        opacity: chromeMouse.containsMouse && !root.isClose ? 1.0 : 0.92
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
