import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: sideBar
    color: "#F8F8F8"

    property int currentIndex: 0
    property string currentRoute: ""
    property var viewIndexToRouteFn: null
    property bool collapsed: false
    /// 由 Main 根据 RBAC 过滤；默认展示全部项
    property var navItems: [
        { iconName: "home", text: qsTr("首页"), viewIndex: 0 },
        { iconName: "gear", text: qsTr("系统设置"), viewIndex: 4 },
        { iconName: "user", text: qsTr("用户管理"), viewIndex: 1 },
        { iconName: "audit", text: qsTr("安全审计"), viewIndex: 5 },
        { iconName: "file", text: qsTr("系统日志"), viewIndex: 6 },
        { iconName: "info", text: qsTr("关于"), viewIndex: 7 },
        { iconName: "key", text: qsTr("License 管理"), viewIndex: 8 }
    ]

    readonly property int expandedWidth: 220
    readonly property int collapsedWidth: 56

    property Item tooltipTarget: null
    property string tooltipText: ""

    signal navItemClicked(var item)

    function syncIndexFromRoute() {
        var idx = -1
        for (var i = 0; i < navItems.length; i++) {
            if (navItems[i].route && navItems[i].route === currentRoute) {
                idx = i
                break
            }
            if (navItems[i].viewIndex !== undefined && viewIndexToRouteFn && viewIndexToRouteFn(navItems[i].viewIndex) === currentRoute) {
                idx = i
                break
            }
        }
        if (idx >= 0)
            currentIndex = idx
    }

    onCurrentRouteChanged: syncIndexFromRoute()
    onNavItemsChanged: Qt.callLater(syncIndexFromRoute)

    Timer {
        id: tooltipShowTimer
        interval: 500
        onTriggered: {
            sideBar.tooltipTarget = sideBar.pendingTooltipTarget
            sideBar.tooltipText = sideBar.pendingTooltipText
        }
    }
    property Item pendingTooltipTarget: null
    property string pendingTooltipText: ""

    SideBarToolTip {
        tipText: sideBar.tooltipText
        targetItem: sideBar.tooltipTarget
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ColumnLayout {
                width: sideBar.width - 2
                spacing: 0

                Repeater {
                    model: sideBar.navItems

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        color: index === sideBar.currentIndex ? "#E3F2FD" : (navMouseArea.containsMouse ? "#EEEEEE" : "transparent")

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 3
                            visible: index === sideBar.currentIndex
                            color: Theme.primaryColor
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: sideBar.collapsed ? 0 : 16
                            anchors.rightMargin: sideBar.collapsed ? 0 : 12
                            spacing: sideBar.collapsed ? 0 : 12

                            Item {
                                Layout.fillWidth: sideBar.collapsed
                                Layout.preferredWidth: sideBar.collapsed ? 1 : 0
                            }
                            SVG {
                                width: 24
                                height: 24
                                iconName: modelData.iconName
                                iconColor: index === sideBar.currentIndex ? Theme.primaryColor : Theme.textSecondary
                            }
                            Item {
                                Layout.fillWidth: sideBar.collapsed
                                Layout.preferredWidth: sideBar.collapsed ? 1 : 0
                            }
                            Text {
                                Layout.fillWidth: !sideBar.collapsed
                                Layout.preferredWidth: sideBar.collapsed ? 0 : -1
                                visible: !sideBar.collapsed
                                text: modelData.text
                                font.pixelSize: Theme.fontSizeBody
                                color: index === sideBar.currentIndex ? Theme.primaryColor : Theme.textPrimary
                            }
                        }

                        MouseArea {
                            id: navMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: {
                                if (containsMouse && sideBar.collapsed) {
                                    sideBar.pendingTooltipTarget = navMouseArea.parent
                                    sideBar.pendingTooltipText = modelData.text
                                    tooltipShowTimer.restart()
                                } else {
                                    if (sideBar.tooltipTarget === navMouseArea.parent) {
                                        sideBar.tooltipTarget = null
                                        sideBar.tooltipText = ""
                                    }
                                    tooltipShowTimer.stop()
                                }
                            }
                            onClicked: {
                                sideBar.currentIndex = index
                                sideBar.navItemClicked(modelData)
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    color: collapseMouseArea.containsMouse ? "#EEEEEE" : "transparent"

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        SVG {
                            width: 18
                            height: 18
                            iconName: sideBar.collapsed ? "chevronRight" : "chevronLeft"
                            iconColor: Theme.textSecondary
                        }

                        Text {
                            visible: !sideBar.collapsed
                            text: "折叠"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textSecondary
                        }
                    }

                    MouseArea {
                        id: collapseMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: {
                            if (containsMouse && sideBar.collapsed) {
                                sideBar.pendingTooltipTarget = collapseMouseArea.parent
                                sideBar.pendingTooltipText = "展开"
                                tooltipShowTimer.restart()
                            } else {
                                if (sideBar.tooltipTarget === collapseMouseArea.parent) {
                                    sideBar.tooltipTarget = null
                                    sideBar.tooltipText = ""
                                }
                                tooltipShowTimer.stop()
                            }
                        }
                        onClicked: sideBar.collapsed = !sideBar.collapsed
                    }
                }
            }
        }
    }
}
