import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/**
 * INESA 工作区多标签：与 Main.inesaHomeTabModel 同步；行含 title、page。
 * page：home | settings | user_mgmt | audit | log | …
 */
Item {
    id: wsRoot
    property var host: ApplicationWindow.window
    property var tabModel: null
    property var chromeStrip: null
    signal featureAction(string id)

    function _onFeat(aid) { featureAction(aid) }

    function _pageRoleForIndex(ix) {
        if (!tabModel || ix < 0 || ix >= tabModel.count)
            return "home"
        var row = tabModel.get(ix)
        if (!row || row.page === undefined || row.page === null)
            return "home"
        var s = String(row.page)
        return s.length > 0 ? s : "home"
    }

    function openWorkTab(pageKey, titleStr) {
        if (!tabModel)
            return
        var key = String(pageKey)
        for (var i = 0; i < tabModel.count; ++i) {
            var row = tabModel.get(i)
            if (row && String(row.page) === key) {
                if (chromeStrip)
                    chromeStrip.currentIndex = i
                return
            }
        }
        tabModel.append( { "title": titleStr, "page": pageKey } )
        if (chromeStrip)
            chromeStrip.currentIndex = tabModel.count - 1
    }

    /// 内置管理页等在标签内承载（page → Loader）；未知 page 回退首页
    function pageComponentForRole(role) {
        var r = String(role)
        if (r === "settings")
            return compSettings
        if (r === "user_mgmt")
            return compUserMgmt
        if (r === "audit")
            return compAudit
        if (r === "log")
            return compLog
        return null
    }

    function _ecHomeContentItem() {
        var pageHost = workPageLoader.item
        if (!pageHost)
            return null
        if (pageHost.ecHomeContent !== undefined)
            return pageHost.ecHomeContent
        if (typeof pageHost.handleHomeAction === "function")
            return pageHost
        return null
    }

    function _navigateEcHomeContent(aid) {
        if (String(_activePageRole) !== "home" && tabModel) {
            for (var i = 0; i < tabModel.count; ++i) {
                var row = tabModel.get(i)
                if (row && String(row.page) === "home") {
                    if (chromeStrip)
                        chromeStrip.currentIndex = i
                    break
                }
            }
        }
        var home = _ecHomeContentItem()
        if (!home || typeof home.handleHomeAction !== "function")
            return false
        home.handleHomeAction(aid)
        return true
    }

    function handleHomeFeature(aid) {
        var w = wsRoot.host
        if (aid === "acq_ms_tune" || aid === "ec_control" || aid === "exp_macro") {
            if (_navigateEcHomeContent(aid))
                return
        }
        if (aid === "proc_eis_fitting") {
            if (_navigateEcHomeContent(aid))
                return
            return
        }
        if (aid === "exp_setup" || aid === "exp_macro") {
            if (aid === "exp_macro" && _navigateEcHomeContent(aid))
                return
            openWorkTab("settings", qsTr("系统设置"))
            return
        }
        if (aid === "exp_records") {
            openWorkTab("log", qsTr("系统日志"))
            return
        }
        _onFeat(aid)
    }

    Component {
        id: compHomeView
        Item {
            anchors.fill: parent
            property alias ecHomeContent: primaryHomeLoader.item

            Loader {
                id: primaryHomeLoader
                anchors.fill: parent
                source: "qrc:/qt/qml/ec/PrimaryUI/qml/home/EcHomeContent.qml"
                onStatusChanged: {
                    if (status === Loader.Error)
                        console.warn("[ec.PrimaryUI] EcHomeContent load failed:", source)
                }
            }

            Connections {
                target: primaryHomeLoader.item
                ignoreUnknownSignals: true
                function onFeatureAction(aid) { wsRoot.handleHomeFeature(aid) }
            }
        }
    }

    Component {
        id: compSettings
        Loader {
            anchors.fill: parent
            source: "qrc:/qt/qml/ec/PrimaryUI/qml/pages/SystemSettingsPage.qml"
            onLoaded: {
                if (item && typeof item.showTitleBar !== "undefined")
                    item.showTitleBar = false
            }
        }
    }
    Component {
        id: compUserMgmt
        Loader {
            anchors.fill: parent
            source: "qrc:/qt/qml/ec/PrimaryUI/qml/pages/UserManagementPage.qml"
            onLoaded: {
                if (item && typeof item.showTitleBar !== "undefined")
                    item.showTitleBar = false
            }
        }
    }
    Component {
        id: compAudit
        Loader {
            anchors.fill: parent
            source: "qrc:/qt/qml/ec/PrimaryUI/qml/pages/AuditLogPage.qml"
            onLoaded: {
                if (item && typeof item.showTitleBar !== "undefined")
                    item.showTitleBar = false
            }
        }
    }
    Component {
        id: compLog
        Loader {
            anchors.fill: parent
            source: "qrc:/qt/qml/ec/PrimaryUI/qml/pages/SystemLogPage.qml"
            onLoaded: {
                if (item && typeof item.showTitleBar !== "undefined")
                    item.showTitleBar = false
            }
        }
    }

    // 子窗口（拖出）：与主区一致，按 page 用 Loader 显示对应工作页
    Component {
        id: detWinComp
        ApplicationWindow {
            id: wnd
            required property string tabTitle
            required property string pageKind
            required property var sink
            property var tabListRef: null
            property var stripRef: null
            /// 与主工作区 pageComponentForRole 一致，拖出页非首页时用 Loader 加载
            property var pageCompFn: null
            width: 1080; height: 700; minimumWidth: 480; minimumHeight: 360; visible: true
            title: wnd.tabTitle

            function _isHome() {
                return !pageKind || pageKind === "home" || String(pageKind).length === 0
            }

            /// 拖出子窗体与 Component 子树分域时，勿把 InesaHome 放在「未实例化的 Component 内」用外层 id
            function _forwardTearHomeFeature(aid) {
                if (aid === "acq_ms_tune" || aid === "ec_control" || aid === "exp_macro") {
                    if (tearoutHomeLoader.item && typeof tearoutHomeLoader.item.handleHomeAction === "function") {
                        tearoutHomeLoader.item.handleHomeAction(aid)
                        return
                    }
                }
                if (aid === "proc_eis_fitting") {
                    if (tearoutHomeLoader.item && typeof tearoutHomeLoader.item.handleHomeAction === "function") {
                        tearoutHomeLoader.item.handleHomeAction(aid)
                        return
                    }
                    return
                }
                if (aid === "exp_setup" || aid === "exp_macro") {
                    if (aid === "exp_macro" && tearoutHomeLoader.item
                            && typeof tearoutHomeLoader.item.handleHomeAction === "function") {
                        tearoutHomeLoader.item.handleHomeAction(aid)
                        return
                    }
                    sink( { "o": "openWorkTab", "p": "settings", "t": qsTr("系统设置") } )
                    return
                }
                if (aid === "exp_records") {
                    sink( { "o": "openWorkTab", "p": "log", "t": qsTr("系统日志") } )
                    return
                }
                if (typeof sink === "function")
                    sink(aid)
            }

            ColumnLayout {
                anchors.fill: parent; spacing: 0; anchors.margins: 0
                ToolBar {
                    Layout.fillWidth: true; Layout.preferredHeight: 40
                    RowLayout {
                        anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 8; spacing: 8
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 24
                            /// title 区域拖动结束时的指针位置可能在主窗口标签栏上，子窗口内 MouseArea 收不到 release；用 DragHandler 读取 centroid
                            DragHandler {
                                id: dockDockDrag
                                target: null
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                onActiveChanged: {
                                    if (dockDockDrag.active)
                                        return
                                    var c = dockDockDrag.centroid
                                    var dx = c.scenePosition.x - c.scenePressPosition.x
                                    var dy = c.scenePosition.y - c.scenePressPosition.y
                                    if (Math.sqrt(dx * dx + dy * dy) < 20)
                                        return
                                    var gp = wnd.contentItem.mapToGlobal(Qt.point(c.scenePosition.x, c.scenePosition.y))
                                    wnd._tryDockToMainTabStrip(gp.x, gp.y)
                                }
                            }
                            Label {
                                anchors.fill: parent
                                text: wnd.title
                                font.pixelSize: Theme.fontSizeBody
                                elide: Text.ElideRight
                                color: Theme.textPrimary
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                        UiActionButton {
                            text: qsTr("合回主窗口")
                            font.pixelSize: Theme.fontSizeHint
                            onClicked: wnd._mergeBack()
                        }
                    }
                }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    Loader {
                        id: tearoutHomeLoader
                        anchors.fill: parent
                        active: wnd._isHome()
                        visible: active
                        source: "qrc:/qt/qml/ec/PrimaryUI/qml/home/EcHomeContent.qml"
                    }
                    Connections {
                        target: tearoutHomeLoader.item
                        ignoreUnknownSignals: true
                        function onFeatureAction(aid) { wnd._forwardTearHomeFeature(aid) }
                    }
                    Loader {
                        anchors.fill: parent
                        active: !wnd._isHome()
                        sourceComponent: (wnd.pageCompFn && typeof wnd.pageCompFn === "function")
                            ? wnd.pageCompFn(String(wnd.pageKind))
                            : null
                    }
                }
            }
            function _mergeBack() {
                if (tabListRef) {
                    var p = wnd._isHome() ? "home" : String(wnd.pageKind)
                    tabListRef.append( { "title": wnd.title, "page": p } )
                }
                if (stripRef)
                    stripRef.currentIndex = (tabListRef && tabListRef.count) ? tabListRef.count - 1 : 0
                wnd.close()
            }

            /// 将子窗口拖回主窗标签条区域释放时合并（与「合回主窗口」一致）
            function _tryDockToMainTabStrip(globalX, globalY) {
                if (!stripRef || stripRef.width <= 0 || stripRef.height <= 0)
                    return false
                var tl = stripRef.mapToGlobal(Qt.point(0, 0))
                var br = stripRef.mapToGlobal(Qt.point(stripRef.width, stripRef.height))
                if (globalX >= tl.x && globalX <= br.x && globalY >= tl.y && globalY <= br.y) {
                    _mergeBack()
                    return true
                }
                return false
            }
        }
    }

    function tearOutWorkTab(index) {
        if (!tabModel || index < 0)
            return
        var r = tabModel.get(index)
        var t = (r && r.title !== undefined) ? r.title : (qsTr("工作区") + String(index))
        var p = (r && r.page !== undefined && r.page !== null) ? String(r.page) : "home"
        tabModel.remove(index, 1)
        if (tabModel.count === 0)
            tabModel.append( { "title": qsTr("INESA 主页"), "page": "home" } )
        if (chromeStrip) {
            if (chromeStrip.currentIndex >= tabModel.count)
                chromeStrip.currentIndex = tabModel.count - 1
        }
        detWinComp.createObject(null, {
            "tabTitle": t, "pageKind": p, "sink": function (a) { _sinkTearout(a) },
            "tabListRef": tabModel, "stripRef": chromeStrip,
            "pageCompFn": function (pk) { return wsRoot.pageComponentForRole(pk) }
        })
    }

    function _sinkTearout(a) {
        if (a && typeof a === "object" && a.o === "openWorkTab") {
            if (a.p && a.t)
                openWorkTab(a.p, a.t)
            return
        }
        if (a && typeof a === "object" && a.o === "openInesaHomeWorkTab") {
            var hw = wsRoot.host
            if (hw && typeof hw.openInesaHomeWorkTab === "function" && a.p && a.t && a.route !== undefined)
                hw.openInesaHomeWorkTab(a.p, a.t, a.route)
            return
        }
        if (typeof a === "string")
            _onFeat(a)
    }

    // 与 ChromeTabStrip 当前选中项一致。勿用 StackLayout+Repeater：Repeater 会多占一层 currentIndex。
    readonly property int _activeTabIndex: {
        if (!tabModel || tabModel.count < 1)
            return 0
        var ci = (chromeStrip && chromeStrip.currentIndex !== undefined) ? chromeStrip.currentIndex : 0
        return Math.max(0, Math.min(ci, tabModel.count - 1))
    }
    readonly property string _activePageRole: _pageRoleForIndex(_activeTabIndex)

    Loader {
        id: workPageLoader
        anchors.fill: parent
        clip: true
        sourceComponent: {
            var c = wsRoot.pageComponentForRole(_activePageRole)
            return c || compHomeView
        }
    }
}
