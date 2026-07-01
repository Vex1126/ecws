import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import qtbase
import QmlBenchtop 1.0 as Bench

ApplicationWindow {
    id: rootWindow

    /// 0 欢迎页 → 1 登录 → 2 主界面
    property int appFlow: 1

    readonly property int authWindowWidth: 800
    readonly property int authWindowHeight: 500
    readonly property int authWindowFlags: Qt.Window | Qt.WindowTitleHint | Qt.WindowSystemMenuHint | Qt.WindowCloseButtonHint | Qt.WindowMinimizeButtonHint
    readonly property int mainWindowFlags: authWindowFlags | Qt.WindowMaximizeButtonHint
    /// 主工作区：无边框，自绘标题行（标签与系统按钮同排）
    readonly property int mainShellFramelessFlags: Qt.Window | Qt.FramelessWindowHint
    // 宽高校准由 applyWindowMode 按 appFlow 设置。勿把 maximum 锁死在 auth 尺寸，否则无法最大化/全屏
    width: authWindowWidth
    height: authWindowHeight
    minimumWidth: 100
    minimumHeight: 100
    maximumWidth: 16777215
    maximumHeight: 16777215
    flags: authWindowFlags
    visibility: Window.Hidden

    /// 统一 Basic 风格下 TextField/TextArea 等未显式指定 color 时的前景色（共性问题）
    palette: Palette {
        text: Theme.inputTextColor
        windowText: Theme.inputTextColor
        placeholderText: Theme.inputPlaceholderTextColor
        brightText: Theme.inputTextColor
    }

    /// 勿将 x/y 绑定到 Screen 居中：拖动时绑定会反复覆盖位置导致闪烁；仅在启动与流程切换时居中一次。
    function centerOnScreen() {
        var s = rootWindow.screen
        if (s) {
            x = Math.round(s.virtualX + (s.width - width) / 2)
            y = Math.round(s.virtualY + (s.height - height) / 2)
            return
        }
        x = Math.round((Screen.width - width) / 2)
        y = Math.round((Screen.height - height) / 2)
    }

  /// Windows：从 Hidden 直接设 Maximized 有时窗口仍不可见，须先 Windowed 再切目标状态。
    function revealWindow(targetVisibility) {
        if (visibility === Window.Hidden && targetVisibility !== Window.Hidden)
            visibility = Window.Windowed
        if (visibility !== targetVisibility)
            visibility = targetVisibility
    }

    function applyWindowMode() {
        if (appFlow === 2) {
            flags = mainShellFramelessFlags
            // 主界面：进入时先最大化；随后允许手动还原、调整大小、最小化/最大化。
            minimumWidth = authWindowWidth
            maximumWidth = 16777215
            minimumHeight = authWindowHeight
            maximumHeight = 16777215
            revealWindow(Window.Maximized)
            return
        }
        if (appFlow === 1) {
            // 登录阶段先以普通窗口显示，避免启动期切换 flags + Maximized 触发平台窗口访问冲突。
            flags = mainWindowFlags
            minimumWidth = authWindowWidth
            maximumWidth = 16777215
            minimumHeight = authWindowHeight
            maximumHeight = 16777215
            revealWindow(Window.Windowed)
            centerOnScreen()
            return
        }
        // 欢迎页：固定 800×500 居中
        flags = authWindowFlags
        revealWindow(Window.Windowed)
        width = authWindowWidth
        height = authWindowHeight
        minimumWidth = authWindowWidth
        maximumWidth = authWindowWidth
        minimumHeight = authWindowHeight
        maximumHeight = authWindowHeight
        centerOnScreen()
    }

    /// INESA 主页多标签，与 InesaWindowTitleBar.inesaStrip 共享
    ListModel {
        id: inesaHomeTabModel
    }

    function _mainShell() {
        return mainShellLoader.item
    }

    function _viewStack() {
        var shell = rootWindow._mainShell()
        return shell ? shell.viewStackItem : null
    }

    function _homeWorkspace() {
        var shell = rootWindow._mainShell()
        return shell ? shell.homeWorkspace : null
    }

    function _titleBar() {
        var shell = rootWindow._mainShell()
        return shell ? shell.titleBar : null
    }

    function initializeAfterCompleted() {
        if (inesaHomeTabModel.count === 0)
            inesaHomeTabModel.append( { "title": qsTr("INESA 主页"), "page": "home" } )
        if (appFlow !== 0)
            applyWindowMode()
        if (appFlow === 2)
            refreshNavAccess()
        loadExitConfirmPreference()
    }

    Component.onCompleted: {
        startupInitTimer.start()
    }

    Timer {
        id: startupInitTimer
        interval: 100
        repeat: false
        onTriggered: rootWindow.initializeAfterCompleted()
    }

    onAppFlowChanged: {
        applyWindowMode()
        Qt.callLater(function() {
            rootWindow.requestActivate()
        })
        if (appFlow === 2) {
            Qt.callLater(refreshNavAccess)
            if (typeof hostSession !== "undefined" && hostSession)
                hostSession.refreshDataStorageFromDb()
            if (typeof dataStoragePathCheck !== "undefined" && dataStoragePathCheck)
                dataStoragePathCheck.refresh()
            if (typeof idleSession !== "undefined" && idleSession && typeof databaseManager !== "undefined" && databaseManager) {
                var m = parseInt(databaseManager.getLoginSetting("idle_timeout_minutes"), 10)
                if (isNaN(m) || m < 1)
                    m = 10
                idleSession.idleTimeoutMinutes = m
                idleSession.restart()
            }
        }
    }
    title: appFlow === 2 ? "质谱仪上位机"
        : (appFlow === 0 ? brandConfig.welcomeTitle : qsTr("登录"))

    // 已移除：侧栏 + 二级 Ribbon + 顶栏一级Tab「系统/帮助」子菜单，改由「文件」菜单与 INESA 主页入口导航
    color: appFlow === 0 ? brandConfig.welcomeBackgroundColor : Theme.backgroundColor

    /// C++ context property; read once here so StatusBar.hostSession does not self-bind.
    readonly property var injectedHostSession: typeof hostSession !== "undefined" ? hostSession : null

    readonly property bool daemonShellAvailable: typeof daemonShell !== "undefined" && daemonShell !== null
    readonly property bool shellInstrumentConnKnown: typeof msEquipmentConnection !== "undefined"
                                                     && msEquipmentConnection !== null
    readonly property bool shellInstrumentOnline: shellInstrumentConnKnown
                                                    && msEquipmentConnection.ethernetConnected
    /// 用户确认退出并已按需发 IPC 后，允许窗口真正关闭
    property bool allowWindowClose: false
    /// 用户勾选“关闭提醒”后，后续关闭窗口不再弹确认框
    property bool suppressExitConfirm: false
    readonly property string exitConfirmSuppressKey: "app.suppress_exit_confirm"

    function loadExitConfirmPreference() {
        if (typeof databaseManager === "undefined" || !databaseManager)
            return
        suppressExitConfirm = databaseManager.getSetting(exitConfirmSuppressKey) === "1"
    }

    function saveExitConfirmPreference() {
        if (typeof databaseManager === "undefined" || !databaseManager)
            return
        databaseManager.setSetting(exitConfirmSuppressKey, suppressExitConfirm ? "1" : "0")
    }

    function applyExitConfirmSuppress(enabled) {
        suppressExitConfirm = enabled
        saveExitConfirmPreference()
    }

    property int currentViewIndex: 0
    property string currentRoute: AppRoutes.builtinHome
    /// builtin:home 固定走 qt-base 内嵌 InesaHomeWorkspace；ms_core 等 isHome 仍注册子菜单/模块，但不在此叠层
    readonly property bool pluginSurfaceActive: typeof workbenchPlugins !== "undefined" && workbenchPlugins
        && workbenchPlugins.mainQmlForRoute(currentRoute).length > 0
        && currentRoute !== AppRoutes.builtinHome
    /// Ec 主壳由 EcTopNavbar 承载窗控时，隐藏 InesaWindowTitleBar
    readonly property bool ecTopNavbarHostsWindowChrome: appFlow === 2
        && currentViewIndex === 0
        && !pluginSurfaceActive

    function viewIndexToRoute(vi) {
        var order = [AppRoutes.builtinHome, AppRoutes.builtinUser, AppRoutes.builtinRole, AppRoutes.builtinFunction, AppRoutes.builtinSettings, AppRoutes.builtinAudit, AppRoutes.builtinLog, AppRoutes.builtinAbout, AppRoutes.builtinLicense, AppRoutes.builtinProcess, AppRoutes.builtinOpsDebug]
        return vi >= 0 && vi < order.length ? order[vi] : AppRoutes.builtinHome
    }

    function routeToViewIndex(route) {
        var m = {}
        m[AppRoutes.builtinHome] = 0
        m[AppRoutes.builtinUser] = 1
        m[AppRoutes.builtinRole] = 2
        m[AppRoutes.builtinFunction] = 3
        m[AppRoutes.builtinSettings] = 4
        m[AppRoutes.builtinAudit] = 5
        m[AppRoutes.builtinLog] = 6
        m[AppRoutes.builtinAbout] = 7
        m[AppRoutes.builtinLicense] = 8
        m[AppRoutes.builtinProcess] = 9
        m[AppRoutes.builtinOpsDebug] = 10
        return m[route] !== undefined ? m[route] : -1
    }

    function navAccessAllowed(viewIndex) {
        if (viewIndex === 0 || viewIndex === 7 || viewIndex === 8 || viewIndex === 9 || viewIndex === 10)
            return true
        if (typeof databaseManager === "undefined" || !databaseManager)
            return true
        if (databaseManager.sessionUserUid <= 0)
            return true
        var map = {
            4: "nav.settings",
            1: "nav.user",
            2: "nav.role",
            3: "nav.func",
            5: "nav.audit",
            6: "nav.log"
        }
        var k = map[viewIndex]
        if (k === undefined)
            return true
        return databaseManager.currentUserHasFunction(k)
    }

    function navAccessAllowedRoute(route) {
        if (!route || route.length === 0)
            return false
        if (typeof databaseManager === "undefined" || !databaseManager)
            return true
        if (databaseManager.sessionUserUid <= 0)
            return true
        if (typeof menuCatalog !== "undefined" && menuCatalog && menuCatalog.routeAllowed(route))
            return true
        var vi = routeToViewIndex(route)
        if (vi >= 0)
            return navAccessAllowed(vi)
        return false
    }

    function syncTopTabFromRoute() {
        // 顶栏不再使用「一级Tab→二级Ribbon」
    }

    function titleForViewIndex(vi) {
        var m = [ qsTr("INESA 主页"), qsTr("用户管理"), qsTr("角色管理"), qsTr("功能管理"), qsTr("系统设置")
            , qsTr("安全审计"), qsTr("系统日志"), qsTr("关于"), qsTr("许可证管理")
            , qsTr("进程管理"), qsTr("设备调试 / 连接") ]
        return (vi >= 0 && vi < m.length) ? m[vi] : qsTr("工作台")
    }

    function navigateToRoute(route) {
        if (!route)
            return
        if (route === AppRoutes.builtinProcess) {
            if (daemonShellAvailable && typeof daemonShell.showProcessManagerWindow === "function") {
                if (daemonShell.showProcessManagerWindow())
                    return
            }
            // IPC 不可用时回退到内置页面，避免点击无响应
        }
        if (route === AppRoutes.builtinOpsDebug) {
            if (daemonShellAvailable && typeof daemonShell.showDeviceConnectionWindow === "function") {
                if (daemonShell.showDeviceConnectionWindow())
                    return
            }
            // IPC 不可用时回退到内置页面，避免点击无响应
        }
        if (route === AppRoutes.processQualitativeAnalysis) {
            if (daemonShellAvailable && typeof daemonShell.showDataProcessWindow === "function") {
                if (daemonShell.showDataProcessWindow())
                    return
            }
            // IPC 不可用时回退到主界面内嵌插件
        }
        if (!navAccessAllowedRoute(route)) {
            accessDeniedDialog.open()
            return
        }
        currentRoute = route
        if (route.indexOf("builtin:") === 0) {
            var vi = routeToViewIndex(route)
            if (vi >= 0) {
                currentViewIndex = vi
                var stack = rootWindow._viewStack()
                if (stack)
                    stack.currentIndex = vi
            }
        }
        syncTopTabFromRoute()
    }

    /// 管理区等：在 INESA 主页标签栏内打开独立 tab（不切换全屏 viewStack）
    function openBuiltinAsHomeTab(pageKey, routeForPermission, title) {
        if (routeForPermission === AppRoutes.builtinOpsDebug) {
            if (daemonShellAvailable && typeof daemonShell.showDeviceConnectionWindow === "function") {
                if (daemonShell.showDeviceConnectionWindow())
                    return
            }
        }
        if (!navAccessAllowedRoute(routeForPermission)) {
            accessDeniedDialog.open()
            return
        }
        currentRoute = AppRoutes.builtinHome
        currentViewIndex = 0
        var stack = rootWindow._viewStack()
        if (stack)
            stack.currentIndex = 0
        var home = rootWindow._homeWorkspace()
        if (home)
            home.openWorkTab(pageKey, title)
    }

    /// 主页内嵌插件页（项目管理、批处理等）：回到 builtin 主页栈并在标签栏打开
    function openInesaHomeWorkTab(pageKey, title, routeForPermission) {
        if (routeForPermission && String(routeForPermission).length > 0 && !navAccessAllowedRoute(routeForPermission)) {
            accessDeniedDialog.open()
            return
        }
        currentRoute = AppRoutes.builtinHome
        currentViewIndex = 0
        var stack = rootWindow._viewStack()
        if (stack)
            stack.currentIndex = 0
        var home = rootWindow._homeWorkspace()
        if (home)
            home.openWorkTab(pageKey, title)
    }

    /// 嵌入主页标签内的页面（如仪器调谐 ×）请求关闭时：移除对应 page 的标签（与 ChromeTabStrip 关闭逻辑一致）
    function closeInesaWorkTabByPage(pageKey) {
        if (!inesaHomeTabModel || inesaHomeTabModel.count <= 1)
            return
        var key = pageKey ? String(pageKey) : ""
        if (!key.length)
            return
        for (var i = 0; i < inesaHomeTabModel.count; ++i) {
            var row = inesaHomeTabModel.get(i)
            if (!row || String(row.page) !== key)
                continue
            inesaHomeTabModel.remove(i, 1)
            var titleBar = rootWindow._titleBar()
            var strip = titleBar ? titleBar.inesaStrip : null
            if (!strip)
                return
            if (strip.currentIndex >= inesaHomeTabModel.count)
                strip.currentIndex = Math.max(0, inesaHomeTabModel.count - 1)
            return
        }
    }

    function refreshNavAccess() {
        if (!navAccessAllowedRoute(currentRoute))
            navigateToRoute(AppRoutes.builtinHome)
        else
            syncTopTabFromRoute()
    }

    /// 用户菜单「退出登录」：结束会话并回到登录页（与空闲超时逻辑一致）
    function returnToLoginScreen() {
        if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionUserUid > 0)
            databaseManager.logoutSession("user")
        if (typeof idleSession !== "undefined" && idleSession && typeof idleSession.stop === "function")
            idleSession.stop()
        while (inesaHomeTabModel.count > 1)
            inesaHomeTabModel.remove(inesaHomeTabModel.count - 1, 1)
        if (inesaHomeTabModel.count === 0)
            inesaHomeTabModel.append({ "title": qsTr("INESA 主页"), "page": "home" })
        currentViewIndex = 0
        currentRoute = AppRoutes.builtinHome
        var stack = rootWindow._viewStack()
        if (stack)
            stack.currentIndex = 0
        appFlow = 1
    }

    readonly property int userManagementViewIndex: 1
    readonly property int roleManagementViewIndex: 2
    readonly property int functionManagementViewIndex: 3
    readonly property int securityAuditViewIndex: 5
    readonly property int systemLogsViewIndex: 6
    readonly property int aboutViewIndex: 7
    readonly property int licenseManagementViewIndex: 8
    readonly property int processManagementViewIndex: 9
    readonly property int opsDebugViewIndex: 10

    /// 欢迎页自检结束后短暂停顿再进入登录（由 WelcomeView.selfCheckCompleted 触发）
    Timer {
        id: welcomeAfterSelfCheckTimer
        interval: 400
        repeat: false
        running: false
        onTriggered: {
            if (rootWindow.appFlow === 0)
                rootWindow.appFlow = 1
        }
    }

    /// 自检异常卡住时的兜底，避免永远停在欢迎页
    Timer {
        id: welcomeSafetyTimer
        interval: 120000
        repeat: false
        running: rootWindow.appFlow === 0 && brandConfig.showWelcomePage
        onTriggered: {
            if (rootWindow.appFlow === 0)
                rootWindow.appFlow = 1
        }
    }

    StackLayout {
        anchors.fill: parent
        currentIndex: rootWindow.appFlow

        WelcomeView {
            id: welcomeView
            Layout.fillWidth: true
            Layout.fillHeight: true
            onSelfCheckCompleted: welcomeAfterSelfCheckTimer.start()
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Loader {
                id: primaryLoginLoader
                anchors.fill: parent
                source: "qrc:/qt/qml/Ms/PrimaryUI/qml/LoginView.qml"
            }

            Connections {
                target: primaryLoginLoader.item
                ignoreUnknownSignals: true
                function onLoginSucceeded() {
                    if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionMustChangePassword)
                        forcedPasswordDialog.open()
                    else
                        rootWindow.appFlow = 2
                }
            }
        }

        Loader {
            id: mainShellLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: rootWindow.appFlow === 2

            sourceComponent: ColumnLayout {
            property alias titleBar: inesaTitleBar
            property alias viewStackItem: viewStack
            property alias homeWorkspace: inesaHomeWorkspace
            spacing: 0

            InesaWindowTitleBar {
                id: inesaTitleBar
                visible: !rootWindow.ecTopNavbarHostsWindowChrome
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? Math.max(Theme.topNavBarHeight, 40) : 0
                Layout.maximumHeight: visible ? -1 : 0
                host: rootWindow
                showInesaChromeTabs: false
                showBackToHome: rootWindow.appFlow === 2 && rootWindow.currentViewIndex !== 0
                viewTitle: rootWindow.titleForViewIndex(rootWindow.currentViewIndex)
                inesaTabModel: inesaHomeTabModel
                inesaHostWindow: rootWindow
                onBackToHomeRequested: rootWindow.navigateToRoute(AppRoutes.builtinHome)
                onInesaTabTearOffRequested: function (ix, gx, gy) {
                    inesaHomeWorkspace.tearOutWorkTab(ix)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                StackLayout {
                        id: viewStack
                        anchors.fill: parent
                        visible: !rootWindow.pluginSurfaceActive
                        currentIndex: rootWindow.currentViewIndex

                        InesaHomeWorkspace {
                            id: inesaHomeWorkspace
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            tabModel: inesaHomeTabModel
                            chromeStrip: inesaTitleBar.inesaStrip
                            onFeatureAction: function (id) {
                                if (id === "content_help")
                                    rootWindow.navigateToRoute(AppRoutes.builtinAbout)
                                else if (id === "content_logout") {
                                    if (typeof databaseManager !== "undefined" && databaseManager)
                                        databaseManager.logoutSession("user")
                                    rootWindow.appFlow = 1
                                }                                 else if (id === "content_change_password")
                                    optionalPasswordDialog.open()
                                else if (id === "mgmt_config")
                                    rootWindow.openBuiltinAsHomeTab("ops_debug", AppRoutes.builtinOpsDebug,
                                        rootWindow.titleForViewIndex(rootWindow.opsDebugViewIndex))
                                else if (id === "mgmt_system")
                                    rootWindow.openBuiltinAsHomeTab("settings", AppRoutes.builtinSettings,
                                        rootWindow.titleForViewIndex(4))
                                else if (id === "nav_user")
                                    rootWindow.openBuiltinAsHomeTab("user_mgmt", AppRoutes.builtinUser,
                                        rootWindow.titleForViewIndex(rootWindow.userManagementViewIndex))
                                else if (id === "nav_audit")
                                    rootWindow.openBuiltinAsHomeTab("audit", AppRoutes.builtinAudit,
                                        rootWindow.titleForViewIndex(rootWindow.securityAuditViewIndex))
                                else if (id === "nav_log")
                                    rootWindow.openBuiltinAsHomeTab("log", AppRoutes.builtinLog,
                                        rootWindow.titleForViewIndex(rootWindow.systemLogsViewIndex))
                                else if (id === "mgmt_backup")
                                    rootWindow.openBuiltinAsHomeTab("settings", AppRoutes.builtinSettings,
                                        rootWindow.titleForViewIndex(4))
                                else {
                                }
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.userManagementViewIndex
                                sourceComponent: userManagementViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.roleManagementViewIndex
                                sourceComponent: roleManagementViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.functionManagementViewIndex
                                sourceComponent: functionManagementViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === 4
                                sourceComponent: systemSettingsViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.securityAuditViewIndex
                                sourceComponent: securityAuditViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.systemLogsViewIndex
                                sourceComponent: systemLogsViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.aboutViewIndex
                                sourceComponent: aboutViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.licenseManagementViewIndex
                                sourceComponent: licenseManagementViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.processManagementViewIndex
                                sourceComponent: processManagementViewComponent
                            }
                        }

                        Item {
                            Loader {
                                anchors.fill: parent
                                active: viewStack.currentIndex === rootWindow.opsDebugViewIndex
                                sourceComponent: opsDebugViewComponent
                            }
                        }
                    }

                    Component {
                        id: userManagementViewComponent
                        Loader {
                            anchors.fill: parent
                            source: "qrc:/qt/qml/Ms/PrimaryUI/qml/pages/UserManagementPage.qml"
                        }
                    }

                    Component {
                        id: roleManagementViewComponent
                        RoleManagementView {}
                    }

                    Component {
                        id: functionManagementViewComponent
                        FunctionManagementView {}
                    }

                    Component {
                        id: systemSettingsViewComponent
                        Loader {
                            anchors.fill: parent
                            source: "qrc:/qt/qml/Ms/PrimaryUI/qml/pages/SystemSettingsPage.qml"
                        }
                    }

                    Component {
                        id: securityAuditViewComponent
                        Loader {
                            anchors.fill: parent
                            source: "qrc:/qt/qml/Ms/PrimaryUI/qml/pages/AuditLogPage.qml"
                        }
                    }

                    Component {
                        id: systemLogsViewComponent
                        Loader {
                            anchors.fill: parent
                            source: "qrc:/qt/qml/Ms/PrimaryUI/qml/pages/SystemLogPage.qml"
                        }
                    }

                    Component {
                        id: aboutViewComponent
                        AboutView {
                            anchors.fill: parent
                        }
                    }

                    Component {
                        id: licenseManagementViewComponent
                        LicenseManagementView {
                            anchors.fill: parent
                        }
                    }

                    Component {
                        id: processManagementViewComponent
                        ProcessManagementView {
                            anchors.fill: parent
                        }
                    }

                    Component {
                        id: opsDebugViewComponent
                        OpsDebugView {
                            anchors.fill: parent
                        }
                    }

                    Loader {
                        id: pluginPageLoader
                        anchors.fill: parent
                        z: 1
                        active: rootWindow.pluginSurfaceActive
                        visible: active
                        source: rootWindow.pluginSurfaceActive ? workbenchPlugins.mainQmlForRoute(rootWindow.currentRoute) : ""
                    }
            }

            Loader {
                id: statusBarLoader
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.statusBarHeight
                active: true
                sourceComponent: StatusBar {
                    deviceDetailDialog: deviceDetailDialogLoader.item
                    hostSession: rootWindow.injectedHostSession
                    instrumentOnlineKnown: rootWindow.shellInstrumentConnKnown
                    instrumentOnline: rootWindow.shellInstrumentOnline
                }
            }
            }
        }
    }

    Loader {
        id: deviceDetailDialogLoader
        active: rootWindow.appFlow === 2
        sourceComponent: DeviceDetailDialog {
            parent: Overlay.overlay || rootWindow.contentItem
        }
    }

    Loader {
        id: closeConfirmDialogLoader
        active: rootWindow.appFlow === 2
        source: "qrc:/qt/qml/Ms/PrimaryUI/qml/dialogs/EcExitConfirmDialog.qml"
        onLoaded: {
            if (!item)
                return
            item.parent = Overlay.overlay || rootWindow.contentItem
            item.titleText = qsTr("提醒")
            item.suppressReminderChecked = rootWindow.suppressExitConfirm
        }
    }

    Connections {
        target: closeConfirmDialogLoader.item
        ignoreUnknownSignals: true
        function onConfirmed() {
            if (closeConfirmDialogLoader.item && closeConfirmDialogLoader.item.suppressReminderChecked)
                rootWindow.applyExitConfirmSuppress(true)
            if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionUserUid > 0)
                databaseManager.logoutSession("user")
            if (rootWindow.daemonShellAvailable)
                daemonShell.requestFullShutdown()
            rootWindow.allowWindowClose = true
            Qt.quit()
        }
        function onCancelled() {
            if (closeConfirmDialogLoader.item && closeConfirmDialogLoader.item.suppressReminderChecked)
                rootWindow.applyExitConfirmSuppress(true)
        }
    }

    onClosing: function (close) {
        if (rootWindow.allowWindowClose) {
            close.accepted = true
            return
        }
        if (rootWindow.suppressExitConfirm) {
            if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionUserUid > 0)
                databaseManager.logoutSession("user")
            if (rootWindow.daemonShellAvailable)
                daemonShell.requestFullShutdown()
            close.accepted = true
            return
        }
        if (!rootWindow.daemonShellAvailable) {
            if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionUserUid > 0)
                databaseManager.logoutSession("user")
            close.accepted = true
            return
        }
        close.accepted = false
        if (closeConfirmDialogLoader.item) {
            closeConfirmDialogLoader.item.messageText = rootWindow.daemonShellAvailable
                ? qsTr("确定要全部退出吗？")
                : qsTr("确定要退出吗？")
            closeConfirmDialogLoader.item.open()
        } else {
            if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionUserUid > 0)
                databaseManager.logoutSession("user")
            if (rootWindow.daemonShellAvailable)
                daemonShell.requestFullShutdown()
            rootWindow.allowWindowClose = true
            close.accepted = true
            Qt.quit()
        }
    }

    Connections {
        target: typeof idleSession !== "undefined" ? idleSession : null
        function onTriggered() {
            if (rootWindow.appFlow !== 2)
                return
            if (typeof databaseManager !== "undefined" && databaseManager && databaseManager.sessionUserUid > 0) {
                databaseManager.logoutSession("idle")
                rootWindow.appFlow = 1
            }
        }
    }

    Connections {
        target: typeof databaseManager !== "undefined" ? databaseManager : null
        function onSessionChanged() {
            if (!databaseManager || rootWindow.appFlow !== 2)
                return
            rootWindow.refreshNavAccess()
            var m = parseInt(databaseManager.getLoginSetting("idle_timeout_minutes"), 10)
            if (isNaN(m) || m < 1)
                m = 10
            if (typeof idleSession !== "undefined" && idleSession) {
                idleSession.idleTimeoutMinutes = m
                idleSession.restart()
            }
        }
    }

    Connections {
        target: typeof workbenchPlugins !== "undefined" ? workbenchPlugins : null
        function onPluginsChanged() {
            if (rootWindow.appFlow === 2)
                rootWindow.refreshNavAccess()
        }
    }

    Connections {
        target: typeof menuCatalog !== "undefined" ? menuCatalog : null
        function onCatalogChanged() {
            if (rootWindow.appFlow === 2)
                rootWindow.refreshNavAccess()
        }
    }

    Bench.AppMessageBox {
        id: accessDeniedDialog
        parent: Overlay.overlay || rootWindow.contentItem
        anchors.centerIn: parent
        width: Math.min(400, rootWindow.width - 80)
        modal: true
        title: qsTr("无权限")
        message: qsTr("当前账号无权访问该功能。")
        standardButtons: 1
        surfaceColor: Theme.surfaceColor
        textColor: Theme.textPrimary
        secondaryTextColor: Theme.textPrimary
        borderColor: Theme.borderColor
        primaryColor: Theme.inesaPrimaryBlue
    }

    ChangePasswordDialog {
        id: optionalPasswordDialog
        parent: Overlay.overlay || rootWindow.contentItem
        mandatory: false
        onPasswordChangeSucceeded: {}
    }

    ChangePasswordDialog {
        id: forcedPasswordDialog
        parent: Overlay.overlay || rootWindow.contentItem
        mandatory: true
        onPasswordChangeSucceeded: rootWindow.appFlow = 2
    }
}
