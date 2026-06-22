import QtQuick
import QtQuick.Controls
import QtQuick.Controls as Qqc
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: root
    signal featureAction(string actionId)

    property string projectRoot: "D:\\Data\\INESAData"
    property int queueWaiting: 0
    /// 队列预计总秒数（展示为 0d 0h 0m 0s）
    property int queueEtaTotalSeconds: 0
    /// 队列总时间（秒），与「预计剩余」独立
    property int queueTotalDurationSeconds: 0
    property string msDeviceReady: "ready"
    property string lcDeviceReady: "ready"
    property bool msConnected: true
    property bool lcConnected: true
    property var projectNameModel: [ qsTr("Default"), qsTr("演示项目-2026") ]

    readonly property bool sessionIsAdmin: (typeof databaseManager !== "undefined" && databaseManager)
        ? databaseManager.currentUserHasRole("管理员") : false
    /// 当前登录用户名（用于用户菜单首行）
    readonly property string sessionUserName: (typeof databaseManager !== "undefined" && databaseManager
        && databaseManager.sessionUsername && String(databaseManager.sessionUsername).length > 0)
        ? String(databaseManager.sessionUsername) : qsTr("未登录")

    /// 顶栏药丸：MS+LC 综合状态（用于单一「就绪」类展示）
    readonly property string combinedDeviceState: {
        if (msDeviceReady === "error" || lcDeviceReady === "error")
            return "error"
        if (msDeviceReady === "warning" || lcDeviceReady === "warning")
            return "warning"
        if (msDeviceReady === "running" || lcDeviceReady === "running")
            return "running"
        if (msDeviceReady === "ready" && lcDeviceReady === "ready")
            return "ready"
        return "warning"
    }

    /// 设计最小视口；更窄时内容区保持至少该宽度并横向滚动，同时可纵向滚动
    readonly property int layoutMinWidth: 1280
    readonly property int layoutMinHeight: 720
    /// 视口较窄时收紧边距与卡片 min 宽（仍满足整体 ≥ layoutMinWidth 时由 Flickable 横滚）
    readonly property bool layoutViewportTight: root.width > 0 && root.width < 1320
    readonly property int _cardH: layoutViewportTight ? 108 : 120
    readonly property int _mgmtCardH: layoutViewportTight ? 92 : 100
    readonly property int _homeSideMargin: layoutViewportTight ? Theme.spacingM : Theme.spacingL
    readonly property int _homeMainGap: layoutViewportTight ? Theme.spacingM : Theme.spacingL
    readonly property int _homeTopRowSpacing: layoutViewportTight ? Theme.spacingXS : Theme.spacingS
    readonly property int _topCardSideMin: layoutViewportTight ? 200 : 240
    readonly property int _topCardSideMax: layoutViewportTight ? 360 : 400
    readonly property int _topCardDeviceMin: layoutViewportTight ? 280 : 360

    function _readyColor(st) {
        if (st === "ready" || st === "running")
            return Theme.successColor
        if (st === "warning")
            return Theme.warningColor
        return Theme.errorColor
    }
    function _readyShort(st) {
        if (st === "ready")
            return qsTr("就绪")
        if (st === "warning")
            return qsTr("等待")
        if (st === "running")
            return qsTr("运行")
        return qsTr("异常")
    }

    function _formatDurationSeconds(totalSeconds) {
        var t = Math.max(0, totalSeconds)
        var s = t % 60
        t = Math.floor(t / 60)
        var m = t % 60
        t = Math.floor(t / 60)
        var h = t % 24
        var d = Math.floor(t / 24)
        return d + "d " + h + "h " + m + "m " + s + "s"
    }

    function _formatQueueEta() {
        return _formatDurationSeconds(queueEtaTotalSeconds)
    }

    readonly property url _homeBrandIcon: {
        if (typeof brandConfig !== "undefined" && brandConfig) {
            const u = brandConfig.logoUrl
            if (u && u.toString().length)
                return u
            const w = brandConfig.welcomeIconUrl
            if (w && w.toString().length)
                return w
        }
        // 资源在 framework/qml/assets/；本文件在 framework/qml/home/，不可用同级 assets/
        return Qt.resolvedUrl("../assets/welcome_icon.png")
    }

    Rectangle { anchors.fill: parent; color: Theme.inesaHomeContentBg }

    InesaQuickNewProjectDialog {
        id: quickNewProjectDialog
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 顶栏：与 v0.1 设计稿一致，全宽 56px、浅字重产品名 + Logo
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            radius: 0
            color: Theme.inesaPrimaryBlue

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root._homeSideMargin
                anchors.rightMargin: root._homeSideMargin
                spacing: Theme.spacingS
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingS
                    Image {
                        Layout.preferredHeight: 40
                        Layout.preferredWidth: 80
                        source: root._homeBrandIcon
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        asynchronous: true
                    }
                    Label {
                        text: qsTr("INESA三重四级质谱仪软件")
                        font.pixelSize: Theme.fontSizeBody
                        font.weight: Font.Light
                        color: "#ffffff"
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                Rectangle {
                    height: 28
                    implicitWidth: combinedPillRow.implicitWidth + 16
                    radius: height * 0.5
                    color: _readyColor(combinedDeviceState)
                    Layout.alignment: Qt.AlignVCenter
                    ToolTip.visible: statusPillHover.hovered
                    ToolTip.text: "MS " + _readyShort(msDeviceReady) + " · LC " + _readyShort(lcDeviceReady)
                    ToolTip.delay: 400
                    HoverHandler {
                        id: statusPillHover
                    }
                    Row {
                        id: combinedPillRow
                        anchors.centerIn: parent
                        spacing: 4
                        Item {
                            width: 16
                            height: 16
                            anchors.verticalCenter: parent.verticalCenter
                            SVG {
                                anchors.fill: parent
                                visible: combinedDeviceState === "ready" || combinedDeviceState === "running"
                                iconName: "checkCircle"
                                iconColor: "#ffffff"
                            }
                            SVG {
                                anchors.fill: parent
                                visible: combinedDeviceState !== "ready" && combinedDeviceState !== "running"
                                iconName: "alert"
                                iconColor: "#ffffff"
                            }
                        }
                        Label {
                            text: _readyShort(combinedDeviceState)
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: true
                            color: "#ffffff"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                RowLayout {
                    spacing: Theme.spacingXS
                    Layout.alignment: Qt.AlignVCenter
                    InesaNotificationCenter {
                        Layout.alignment: Qt.AlignVCenter
                        showDeviceReadyRow: false
                        chromeForeground: "#ffffff"
                    }
                    ToolButton {
                        id: userIconBtn
                        flat: true
                        padding: 0
                        display: AbstractButton.IconOnly
                        hoverEnabled: true
                        implicitWidth: 28
                        implicitHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: userContentMenu.open()
                        background: Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: userIconBtn.down ? "#5a6578" : (userIconBtn.hovered ? "#4a5568" : "#3d4a5c")
                            border.width: 1
                            border.color: userIconBtn.hovered ? "#9EC5EB" : "#7EB8E8"
                        }
                        contentItem: Item {
                            implicitWidth: 28
                            implicitHeight: 28
                            SVG {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                iconName: "user"
                                iconColor: "#ffffff"
                            }
                        }
                    }
                    ToolButton {
                        id: adminGearBtn
                        flat: true
                        padding: 0
                        visible: sessionIsAdmin
                        display: AbstractButton.IconOnly
                        hoverEnabled: true
                        implicitWidth: 28
                        implicitHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: adminMenu.open()
                        background: Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: adminGearBtn.down ? "#5a6578" : (adminGearBtn.hovered ? "#4a5568" : "#3d4a5c")
                            border.width: 1
                            border.color: adminGearBtn.hovered ? "#9EC5EB" : "#7EB8E8"
                        }
                        contentItem: Item {
                            implicitWidth: 28
                            implicitHeight: 28
                            SVG {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                iconName: "gear"
                                iconColor: "#ffffff"
                            }
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 20
                        Layout.alignment: Qt.AlignVCenter
                        color: "#66ffffff"
                    }
                    ToolButton {
                        id: helpHeaderBtn
                        flat: true
                        padding: 2
                        display: AbstractButton.IconOnly
                        hoverEnabled: true
                        implicitWidth: 28
                        implicitHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: featureAction("content_help")
                        ToolTip.visible: helpHeaderBtn.hovered
                        ToolTip.delay: 400
                        ToolTip.text: qsTr("帮助")
                        contentItem: Item {
                            implicitWidth: 22
                            implicitHeight: 22
                            SVG {
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                iconName: "help"
                                iconColor: "#ffffff"
                            }
                        }
                    }
                }
            }
        }

        Flickable {
            id: homeBodyFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            interactive: contentWidth > width
            contentWidth: homeBodyInner.width
            contentHeight: height

            Item {
                id: homeBodyInner
                width: Math.max(root.layoutMinWidth, homeBodyFlick.width)
                height: homeBodyFlick.height

                ColumnLayout {
                    id: homeBodyColumn
                    anchors.fill: parent
                    spacing: 0

        // 顶区三列：左项目 · 中设备 · 右队列（纵向尽量紧凑）
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 142
            Layout.maximumHeight: 178
            Layout.topMargin: Theme.spacingM
            Layout.leftMargin: root._homeSideMargin
            Layout.rightMargin: root._homeSideMargin
            spacing: root._homeTopRowSpacing

            Rectangle {
                Layout.fillWidth: true
                Layout.minimumWidth: root._topCardSideMin
                Layout.maximumWidth: root._topCardSideMax
                Layout.fillHeight: true
                radius: Theme.radiusLarge
                color: Theme.inesaPanelSurface
                border.width: 1
                border.color: "#E2E6EC"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingXS

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXS
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 4
                            height: 16
                            radius: 2
                            color: Theme.inesaPrimaryBlue
                        }
                        Label {
                            text: qsTr("项目")
                            font.pixelSize: Theme.fontSizeBody
                            font.bold: true
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXS
                        FigmaComboBox {
                            id: projCmb
                            model: projectNameModel
                            currentIndex: 0
                            font.pixelSize: Theme.fontSizeSmall
                            Layout.fillWidth: true
                            implicitHeight: 28
                        }
                        FigmaButton {
                            id: addProjBtn
                            implicitWidth: 28
                            implicitHeight: 28
                            padding: 0
                            topPadding: 0
                            bottomPadding: 0
                            leftPadding: 0
                            rightPadding: 0
                            hoverEnabled: true
                            onClicked: quickNewProjectDialog.open()
                            background: Rectangle {
                                implicitWidth: 28
                                implicitHeight: 28
                                radius: Theme.radiusSmall
                                color: addProjBtn.pressed ? "#1a5a97"
                                       : (addProjBtn.hovered ? "#2E7EC4" : Theme.inesaPrimaryBlue)
                            }
                            contentItem: Item {
                                implicitWidth: 28
                                implicitHeight: 28
                                SVG {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    iconName: "plus"
                                    iconColor: "#ffffff"
                                }
                            }
                        }
                    }
                    Label {
                        text: qsTr("In Root: %1").arg(projectRoot)
                        font.pixelSize: Theme.fontSizeStatus
                        color: Theme.textSecondary
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        maximumLineCount: 2
                        verticalAlignment: Text.AlignTop
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.minimumWidth: root._topCardDeviceMin
                Layout.fillHeight: true
                radius: Theme.radiusLarge
                color: Theme.inesaPanelSurface
                border.width: 1
                border.color: "#E2E6EC"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingXS
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXS
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 4
                            height: 16
                            radius: 2
                            color: Theme.inesaPrimaryBlue
                        }
                        Label {
                            text: qsTr("设备")
                            font.pixelSize: Theme.fontSizeBody
                            font.bold: true
                            color: Theme.textPrimary
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        FigmaButton {
                            text: qsTr("详情")
                            font.pixelSize: Theme.fontSizeSmall
                            implicitHeight: 26
                            padding: Theme.spacingXS
                            onClicked: deviceStatusDialog.open()
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXS

                        InesaDeviceStatusCard {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            deviceName: "INESA MS System"
                            modelName: qsTr("INESA Triple Quad")
                            serialNo: "MS2026-001"
                            readyState: msDeviceReady
                            attr1Label: qsTr("通讯")
                            attr1Value: msConnected ? qsTr("已连接") : qsTr("未连接")
                            attr2Label: qsTr("真空")
                            attr2Value: qsTr("正常")
                            attr3Label: qsTr("离子源")
                            attr3Value: "ESI+"
                            onDetailClicked: featureAction("home_device_ms_detail")
                        }
                        InesaDeviceStatusCard {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            deviceName: qsTr("LC System")
                            modelName: qsTr("INESA LC-3000")
                            serialNo: "LC2026-008"
                            readyState: lcDeviceReady
                            attr1Label: qsTr("通讯")
                            attr1Value: lcConnected ? qsTr("已连接") : qsTr("未连接")
                            attr2Label: qsTr("系统压力")
                            attr2Value: qsTr("稳定")
                            attr3Label: qsTr("流动相")
                            attr3Value: qsTr("乙腈-水")
                            onDetailClicked: featureAction("home_device_lc_detail")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.minimumWidth: root._topCardSideMin
                Layout.maximumWidth: root._topCardSideMax
                Layout.fillHeight: true
                radius: Theme.radiusLarge
                color: Theme.inesaPanelSurface
                border.width: 1
                border.color: "#E2E6EC"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingXS

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXS
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 4
                            height: 16
                            radius: 2
                            color: Theme.inesaPrimaryBlue
                        }
                        Label {
                            text: qsTr("序列")
                            font.pixelSize: Theme.fontSizeBody
                            font.bold: true
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingXS
                            Label {
                                text: qsTr("等待采集样品数:")
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textSecondary
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                text: String(queueWaiting)
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textPrimary
                                horizontalAlignment: Text.AlignRight
                                Layout.minimumWidth: 48
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingXS
                            Label {
                                text: qsTr("预计剩余时间:")
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textSecondary
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                text: _formatDurationSeconds(queueEtaTotalSeconds)
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textPrimary
                                horizontalAlignment: Text.AlignRight
                                Layout.minimumWidth: 120
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingXS
                            Label {
                                text: qsTr("队列总时间:")
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textSecondary
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                text: _formatDurationSeconds(queueTotalDurationSeconds)
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.textPrimary
                                horizontalAlignment: Text.AlignRight
                                Layout.minimumWidth: 120
                            }
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }

        // 三主栏：采集 / 处理 / 管理
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 300
            Layout.leftMargin: root._homeSideMargin
            Layout.rightMargin: root._homeSideMargin
            Layout.bottomMargin: root._homeSideMargin
            spacing: root._homeMainGap

            // —— 采集 ——
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radiusLarge
                color: Theme.inesaPanelSurface
                border.width: 1
                border.color: "#E2E6EC"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingM

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingS
                        Rectangle { width: 4; height: 20; radius: 2; color: Theme.inesaPrimaryBlue }
                        Label {
                            text: qsTr("采集")
                            font.pixelSize: Theme.fontSizeH3
                            font.bold: true
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        columns: 2
                        rowSpacing: Theme.spacingM
                        columnSpacing: Theme.spacingM

                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._cardH
                            label: qsTr("项目管理(Project)")
                            iconName: "file"
                            onTriggered: featureAction("nav_project_mgmt")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._cardH
                            label: qsTr("方法管理(Method)")
                            iconName: "msMethod"
                            onTriggered: featureAction("acq_ms_method")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            Layout.preferredHeight: root._cardH
                            label: qsTr("调谐校准(Tune)")
                            iconName: "msTune"
                            onTriggered: featureAction("acq_ms_tune")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._cardH
                            label: qsTr("序列管理(Sequence)")
                            iconName: "queue"
                            onTriggered: featureAction("acq_sequence")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._cardH
                            label: qsTr("批处理(Batch)")
                            iconName: "batch"
                            onTriggered: featureAction("acq_batch")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }

            // —— 处理 ——
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radiusLarge
                color: Theme.inesaPanelSurface
                border.width: 1
                border.color: "#E2E6EC"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingM

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingS
                        Rectangle { width: 4; height: 20; radius: 2; color: Theme.inesaPrimaryBlue }
                        Label {
                            text: qsTr("处理")
                            font.pixelSize: Theme.fontSizeH3
                            font.bold: true
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        columns: 2
                        rowSpacing: Theme.spacingM
                        columnSpacing: Theme.spacingM

                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._cardH
                            label: qsTr("数据浏览 (Explorer)")
                            iconName: "dataExplorer"
                            onTriggered: featureAction("proc_explorer")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._cardH
                            label: qsTr("方法库 (Library)")
                            iconName: "books"
                            onTriggered: featureAction("proc_library")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            Layout.preferredHeight: root._cardH
                            label: qsTr("定性分析 (Qualitative)")
                            iconName: "qualPeak"
                            onTriggered: featureAction("proc_qualitative")
                        }
                        InesaFeatureCardPrimary {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            Layout.preferredHeight: root._cardH
                            label: qsTr("定量分析 (Quantitative)")
                            iconName: "barChart"
                            onTriggered: featureAction("proc_quantitative")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }

            // —— 管理 ——
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radiusLarge
                color: Theme.inesaPanelSurface
                border.width: 1
                border.color: "#E2E6EC"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingM

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingS
                        Rectangle { width: 3; height: 16; radius: 1; color: "#9CA3AF" }
                        Label {
                            text: qsTr("管理")
                            font.pixelSize: Theme.fontSizeBody
                            font.weight: Font.Medium
                            color: "#4B5563"
                            Layout.fillWidth: true
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        columns: 2
                        rowSpacing: Theme.spacingM
                        columnSpacing: Theme.spacingM

                        InesaFeatureCardManagement {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._mgmtCardH
                            label: qsTr("设备配置 (Configuration)")
                            iconName: "slidersH"
                            onTriggered: featureAction("mgmt_config")
                        }
                        InesaFeatureCardManagement {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._mgmtCardH
                            label: qsTr("用户管理 (User Management)")
                            iconName: "user"
                            onTriggered: featureAction("nav_user")
                        }
                        InesaFeatureCardManagement {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._mgmtCardH
                            label: qsTr("系统设置 (System Settings)")
                            iconName: "gear"
                            onTriggered: featureAction("mgmt_system")
                        }
                        InesaFeatureCardManagement {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._mgmtCardH
                            label: qsTr("安全审计 (Security Audit)")
                            iconName: "shield"
                            onTriggered: featureAction("nav_audit")
                        }
                        InesaFeatureCardManagement {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._mgmtCardH
                            label: qsTr("系统备份 (Backup)")
                            iconName: "save"
                            onTriggered: featureAction("mgmt_backup")
                        }
                        InesaFeatureCardManagement {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root._mgmtCardH
                            label: qsTr("系统日志 (System Log)")
                            iconName: "file"
                            onTriggered: featureAction("nav_log")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
                }
            }
        }

    }

    Popup {
        id: userContentMenu
        width: 240; padding: 0; modal: true; focus: true; closePolicy: Popup.CloseOnPressOutside
        parent: Overlay.overlay
        onOpened: {
            var g = userIconBtn.mapToItem(Overlay.overlay, 0, userIconBtn.height)
            x = Math.max(8, Math.min(g.x, Overlay.overlay.width - width - 8)); y = g.y
        }
        background: Rectangle { color: Theme.surfaceColor; border.width: 1; border.color: Theme.borderColor; radius: Theme.radiusSmall }
        contentItem: Column { width: parent.width; spacing: 0
            // 首行：当前用户名（仅展示）
            Rectangle {
                width: parent.width; height: 44; color: "#F0F2F4"
                Text {
                    id: userNameLine
                    anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                    text: root.sessionUserName; font.pixelSize: Theme.fontSizeBody; font.bold: true; color: Theme.inesaPrimaryBlue
                    elide: Text.ElideRight; width: parent.width
                }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.borderColor }
            Rectangle { width: parent.width; height: 40; color: um1.containsMouse ? "#F5F5F5" : "transparent"
                Text { anchors.centerIn: parent; text: qsTr("修改密码"); font.pixelSize: Theme.fontSizeSmall; color: Theme.textPrimary } 
                MouseArea { id: um1; anchors.fill: parent; onClicked: { userContentMenu.close(); featureAction("content_change_password") } } }
            Rectangle { width: parent.width; height: 1; color: Theme.borderColor }
            Rectangle { width: parent.width; height: 40; color: um2.containsMouse ? "#F5F5F5" : "transparent"
                Text { anchors.centerIn: parent; text: qsTr("退出登录"); font.pixelSize: Theme.fontSizeSmall; color: Theme.textPrimary } 
                MouseArea { id: um2; anchors.fill: parent; onClicked: { userContentMenu.close(); featureAction("content_logout") } } }
        }
    }

    Popup {
        id: adminMenu
        width: 200; padding: 0; modal: true; focus: true; closePolicy: Popup.CloseOnPressOutside
        parent: Overlay.overlay
        onOpened: {
            var g = adminGearBtn.mapToItem(Overlay.overlay, 0, adminGearBtn.height)
            x = Math.max(8, Math.min(g.x, Overlay.overlay.width - width - 8)); y = g.y
        }
        background: Rectangle { color: Theme.surfaceColor; border.width: 1; border.color: Theme.borderColor; radius: Theme.radiusSmall }
        contentItem: Column { width: parent.width; spacing: 0
            Rectangle { width: parent.width; height: 40; color: am0.containsMouse ? "#F5F5F5" : "transparent"
                Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: qsTr("设备配置"); font.pixelSize: Theme.fontSizeSmall }
                MouseArea { id: am0; anchors.fill: parent; onClicked: { adminMenu.close(); featureAction("mgmt_config") } } }
            Rectangle { width: parent.width; height: 40; color: am1.containsMouse ? "#F5F5F5" : "transparent"
                Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: qsTr("系统设置"); font.pixelSize: Theme.fontSizeSmall }
                MouseArea { id: am1; anchors.fill: parent; onClicked: { adminMenu.close(); featureAction("mgmt_system") } } }
            Rectangle { width: parent.width; height: 40; color: am2.containsMouse ? "#F5F5F5" : "transparent"
                Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: qsTr("备份与恢复"); font.pixelSize: Theme.fontSizeSmall }
                MouseArea { id: am2; anchors.fill: parent; onClicked: { adminMenu.close(); featureAction("mgmt_backup") } } }
        }
    }

    Qqc.Dialog {
        id: deviceStatusDialog
        title: qsTr("设备状态")
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(480, ApplicationWindow.window ? ApplicationWindow.window.width - 48 : 480)
        standardButtons: Qqc.Dialog.Close

        ColumnLayout {
            width: parent.width
            spacing: Theme.spacingM

            Label {
                text: qsTr("INESA MS System")
                font.pixelSize: Theme.fontSizeBody
                font.bold: true
                color: Theme.textPrimary
                Layout.fillWidth: true
            }
            Label {
                text: qsTr("就绪: %1").arg(root._readyShort(root.msDeviceReady))
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
                Layout.fillWidth: true
            }
            Label {
                text: qsTr("通讯: %1").arg(root.msConnected ? qsTr("已连接") : qsTr("未连接"))
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.borderColor
            }

            Label {
                text: qsTr("LC System")
                font.pixelSize: Theme.fontSizeBody
                font.bold: true
                color: Theme.textPrimary
                Layout.fillWidth: true
            }
            Label {
                text: qsTr("就绪: %1").arg(root._readyShort(root.lcDeviceReady))
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
                Layout.fillWidth: true
            }
            Label {
                text: qsTr("通讯: %1").arg(root.lcConnected ? qsTr("已连接") : qsTr("未连接"))
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
                Layout.fillWidth: true
            }
        }
    }
}
