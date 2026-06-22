import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import qtbase
import QmlBenchtop 1.0

/**
 * 与系统最小化/最大化/关闭同排：左为子页返回或 INESA 标签，中后段为可拖拽区，右为窗控（不在此显示用户名；主页内用户菜单见 InesaHomeContent）。
 * 需配合 ApplicationWindow 使用 Qt.FramelessWindowHint。
 */
Rectangle {
    id: titleBar
    color: Theme.surfaceColor
    height: Math.max(Theme.topNavBarHeight, 40)

    property var host: null
    property string viewTitle: ""
    property bool showBackToHome: false
    property bool showInesaChromeTabs: false
    property var inesaTabModel: null
    property var inesaHostWindow: null

    signal backToHomeRequested()
    signal inesaTabTearOffRequested(int index, real globalX, real globalY)

    readonly property alias inesaStrip: inesaChromeStrip

    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1
        color: Theme.borderColor
    }

    RowLayout {
        id: topRow; anchors.fill: parent; spacing: 0; anchors.leftMargin: 4; anchors.rightMargin: 0

        RowLayout {
            visible: showBackToHome; spacing: 8; Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
            Label { text: viewTitle; font.pixelSize: Theme.fontSizeBody; font.bold: true; color: Theme.textPrimary; elide: Text.ElideRight; Layout.maximumWidth: 480 }
            FigmaButton { text: qsTr("返回 INESA 主页"); font.pixelSize: Theme.fontSizeHint; flat: true; onClicked: backToHomeRequested() }
        }

        ChromeTabStrip {
            id: inesaChromeStrip; visible: showInesaChromeTabs && inesaTabModel
            model: inesaTabModel; hostWindow: inesaHostWindow; tearBoundsItem: titleBar; height: 36
            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter; Layout.fillWidth: false
            onTabCloseRequested: function (ix) {
                if (!inesaTabModel || inesaTabModel.count <= 1)
                    return
                inesaTabModel.remove(ix, 1)
                if (inesaChromeStrip.currentIndex >= inesaTabModel.count)
                    inesaChromeStrip.currentIndex = Math.max(0, inesaTabModel.count - 1)
            }
            onTabTearOffRequested: function (ix, gx, gy) { inesaTabTearOffRequested(ix, gx, gy) }
        }

        Item {
            id: dragPad; Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumWidth: 8; z: 0
            MouseArea {
                anchors.fill: parent; acceptedButtons: Qt.LeftButton; hoverEnabled: false
                onDoubleClicked: {
                    if (!host) return
                    if (host.visibility === Window.Maximized) host.showNormal()
                    else host.showMaximized()
                }
                onPressed: function (e) { if (e.button === Qt.LeftButton && host) host.startSystemMove() }
            }
        }

        Row {
            id: windowControls
            spacing: 0
            Layout.alignment: Qt.AlignTop
            z: 1

            InesaWindowChromeControl {
                host: titleBar.host
                controlKind: 0
            }
            InesaWindowChromeControl {
                host: titleBar.host
                controlKind: 1
            }
            InesaWindowChromeControl {
                host: titleBar.host
                controlKind: 2
            }
        }
    }
}

