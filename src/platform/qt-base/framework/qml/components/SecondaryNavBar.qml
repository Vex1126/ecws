import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: secondaryNavBar
    color: Theme.surfaceColor

    property int currentTopTabIndex: 0
    property int currentIndex: 0
    property string currentRoute: ""
    property var viewIndexToRouteFn: null
    property real contentLeftMargin: 220
    property real contentRightMargin: 280

    signal navItemClicked(var item)

    property var menuGroups: [
        [{ iconName: "home", text: qsTr("首页"), route: AppRoutes.builtinHome }],
        [
            { iconName: "gear", text: qsTr("系统设置"), route: AppRoutes.builtinSettings, viewIndex: 4 },
            { iconName: "user", text: qsTr("用户管理"), route: AppRoutes.builtinUser, viewIndex: 1 },
            { iconName: "audit", text: qsTr("安全策略与审计"), route: AppRoutes.builtinAudit, viewIndex: 5 },
            { iconName: "file", text: qsTr("日志管理"), route: AppRoutes.builtinLog, viewIndex: 6 }
        ],
        [
            { iconName: "info", text: qsTr("关于"), route: AppRoutes.builtinAbout, viewIndex: 7 },
            { iconName: "key", text: qsTr("许可证管理"), route: AppRoutes.builtinLicense, viewIndex: 8 },
            { iconName: "file", text: qsTr("进程管理"), route: AppRoutes.builtinProcess, viewIndex: 9 },
            { iconName: "methodEdit", text: qsTr("运维调试"), route: AppRoutes.builtinOpsDebug, viewIndex: 10 }
        ]
    ]

    readonly property var currentSubItems: {
        var idx = Math.min(currentTopTabIndex, menuGroups.length - 1)
        return menuGroups[idx] || menuGroups[0]
    }

    function syncIndexFromRoute() {
        var items = currentSubItems
        for (var i = 0; i < items.length; i++) {
            var it = items[i]
            if (it.route !== undefined && it.route === currentRoute) {
                currentIndex = i
                return
            }
            if (it.viewIndex !== undefined && viewIndexToRouteFn && viewIndexToRouteFn(it.viewIndex) === currentRoute) {
                currentIndex = i
                return
            }
        }
    }

    onCurrentTopTabIndexChanged: currentIndex = 0

    onCurrentRouteChanged: syncIndexFromRoute()
    onMenuGroupsChanged: Qt.callLater(syncIndexFromRoute)

    ScrollView {
        id: scrollView
        anchors.fill: parent
        clip: true

        Item {
            id: contentItem
            x: contentLeftMargin
            width: Math.max(secondaryNavBar.width - contentLeftMargin - contentRightMargin, secondaryTabRow.implicitWidth)
            height: secondaryNavBar.height

            Row {
                id: secondaryTabRow
                anchors.centerIn: parent
                height: parent.height - 10
                spacing: Theme.spacingS

                Repeater {
                    model: secondaryNavBar.currentSubItems

                    delegate: Rectangle {
                        id: secTab
                        required property int index
                        required property var modelData
                        property bool checked: index === secondaryNavBar.currentIndex
                        property bool hovered: secTabMouse.containsMouse
                        implicitWidth: Math.max(112, secTabInner.implicitWidth + Theme.spacingM * 2)
                        implicitHeight: Math.max(40, secTabInner.implicitHeight + Theme.spacingS * 2)
                        height: parent.height - 4
                        radius: Theme.radiusSmall
                        color: checked ? Theme.primaryColor : (hovered ? "#f5f9fc" : "#ffffff")
                        border.width: 1
                        border.color: checked ? Theme.primaryColor : Theme.borderColor

                        RowLayout {
                            id: secTabInner
                            anchors.centerIn: parent
                            spacing: Theme.spacingS

                            Item {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                Layout.alignment: Qt.AlignVCenter
                                visible: !!modelData.iconName || !!modelData.icon

                                SVG {
                                    anchors.centerIn: parent
                                    visible: !!modelData.iconName
                                    width: 26
                                    height: 26
                                    iconName: modelData.iconName || "home"
                                    iconColor: secTab.checked ? "#ffffff" : Theme.textPrimary
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: !modelData.iconName
                                    text: modelData.icon || ""
                                    font.pixelSize: Theme.fontSizeBody
                                    color: secTab.checked ? "#ffffff" : Theme.textPrimary
                                }
                            }

                            Label {
                                text: modelData.text
                                font.pixelSize: Theme.fontSizeCaption
                                color: secTab.checked ? "#ffffff" : Theme.textPrimary
                                elide: Text.ElideRight
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        MouseArea {
                            id: secTabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                secondaryNavBar.currentIndex = index
                                secondaryNavBar.navItemClicked(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
