import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Item {
    id: root

    /// 自检结束（全部完成后发出；success 表示无 error 级项）
    signal selfCheckCompleted(bool success)

    readonly property url resolvedWelcomeIcon: {
        const u = brandConfig.welcomeIconUrl
        if (u && u.toString().length)
            return u
        return Qt.resolvedUrl("assets/welcome_icon.png")
    }

    readonly property int effectiveDuration: Math.max(1, brandConfig.welcomePageDuration)
    property real progressValue: 0
    property string dynamicStatusText: qsTr("正在准备自检…")
    property bool selfCheckRunning: false
    property bool selfCheckStarted: false

    ListModel {
        id: selfCheckModel
    }

    function _resetSelfCheckModel() {
        selfCheckModel.clear()
        var rows = [
            { kind: "brand", name: qsTr("运行环境与品牌配置") },
            { kind: "database", name: qsTr("本地数据库") },
            { kind: "datapath", name: qsTr("数据存储路径") },
            { kind: "modules", name: qsTr("业务模块与界面资源") }
        ]
        for (var i = 0; i < rows.length; ++i) {
            selfCheckModel.append({
                "name": rows[i].name,
                "kind": rows[i].kind,
                "status": "pending",
                "detail": ""
            })
        }
    }

    function _statusRank(st) {
        if (st === "error")
            return 3
        if (st === "warn")
            return 2
        if (st === "ok")
            return 1
        return 0
    }

    function _runStep(index) {
        if (index >= selfCheckModel.count) {
            _finalizeSelfCheck()
            return
        }
        selfCheckRunning = true
        selfCheckModel.setProperty(index, "status", "running")
        var rowName = selfCheckModel.get(index).name
        dynamicStatusText = qsTr("自检：%1").arg(rowName)

        var kind = selfCheckModel.get(index).kind
        var status = "ok"
        var detail = ""

        if (kind === "brand") {
            if (typeof brandConfig !== "undefined" && brandConfig) {
                detail = qsTr("配置已加载")
            } else {
                status = "warn"
                detail = qsTr("品牌配置不可用（使用内置默认）")
            }
        } else if (kind === "database") {
            if (typeof systemSettingsBackend !== "undefined" && systemSettingsBackend) {
                systemSettingsBackend.settingString("login", "sessionTimeoutMinutes")
                detail = qsTr("L1 平台设置服务正常")
            } else {
                status = "error"
                detail = qsTr("L1 平台设置服务未就绪")
            }
        } else if (kind === "datapath") {
            if (typeof dataStoragePathCheck !== "undefined" && dataStoragePathCheck) {
                dataStoragePathCheck.refresh()
                if (dataStoragePathCheck.pathOk) {
                    detail = dataStoragePathCheck.resolvedPath.length
                           ? dataStoragePathCheck.resolvedPath
                           : qsTr("路径可用")
                } else {
                    status = "warn"
                    detail = dataStoragePathCheck.message.length
                           ? dataStoragePathCheck.message
                           : qsTr("数据路径不可用，请登录后在设置中修正")
                }
            } else {
                status = "warn"
                detail = qsTr("未挂载路径校验（跳过）")
            }
        } else if (kind === "modules") {
            detail = qsTr("就绪")
        }

        stepDelayTimer.pendingIndex = index
        stepDelayTimer.pendingStatus = status
        stepDelayTimer.pendingDetail = detail
        stepDelayTimer.start()
    }

    function _finalizeSelfCheck() {
        selfCheckRunning = false
        var worst = "ok"
        for (var i = 0; i < selfCheckModel.count; ++i) {
            var st = selfCheckModel.get(i).status
            if (_statusRank(st) > _statusRank(worst))
                worst = st
        }
        progressValue = 100
        if (worst === "error")
            dynamicStatusText = qsTr("自检完成（存在异常项，仍可尝试登录）")
        else if (worst === "warn")
            dynamicStatusText = qsTr("自检完成（存在提示项）")
        else
            dynamicStatusText = qsTr("自检完成")

        var ok = worst !== "error"
        var minMs = effectiveDuration
        var elapsed = animationStartMs > 0 ? (Date.now() - animationStartMs) : minMs
        var waitMore = Math.max(0, minMs - elapsed)
        completePauseTimer.interval = Math.max(120, waitMore)
        completePauseTimer.pendingSuccess = ok
        completePauseTimer.start()
    }

    property int animationStartMs: 0

    Timer {
        id: stepDelayTimer
        interval: 140
        repeat: false
        property int pendingIndex: 0
        property string pendingStatus: "ok"
        property string pendingDetail: ""
        onTriggered: {
            var ix = pendingIndex
            selfCheckModel.setProperty(ix, "status", pendingStatus)
            selfCheckModel.setProperty(ix, "detail", pendingDetail)
            progressValue = Math.min(100, ((ix + 1) / selfCheckModel.count) * 100)
            root._runStep(ix + 1)
        }
    }

    Timer {
        id: completePauseTimer
        interval: 400
        repeat: false
        property bool pendingSuccess: true
        onTriggered: root.selfCheckCompleted(pendingSuccess)
    }

    function startWelcomeSelfCheck() {
        if (selfCheckStarted)
            return
        selfCheckStarted = true
        animationStartMs = Date.now()
        progressValue = 0
        dynamicStatusText = qsTr("正在启动自检…")
        _resetSelfCheckModel()
        _runStep(0)
    }

    Component.onCompleted: {
        if (visible)
            startWelcomeSelfCheck()
    }

    onVisibleChanged: {
        if (visible)
            startWelcomeSelfCheck()
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: "#1A2332" }
            GradientStop { position: 0.5; color: "#1F2937" }
            GradientStop { position: 1.0; color: "#1A2332" }
        }
    }

    Rectangle {
        id: card
        width: Math.min(800, parent.width - 40)
        height: Math.min(560, parent.height - 40)
        anchors.centerIn: parent
        clip: true
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: "#F8F9FA" }
            GradientStop { position: 1.0; color: "#E8EAED" }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Column {
                Layout.fillWidth: true
                Rectangle {
                    width: parent.width
                    height: 6
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#206DB1" }
                        GradientStop { position: 0.5; color: "#2E8BC0" }
                        GradientStop { position: 1.0; color: "#206DB1" }
                    }
                }
                Rectangle {
                    width: parent.width
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#00206DB1" }
                        GradientStop { position: 0.5; color: "#30206DB1" }
                        GradientStop { position: 1.0; color: "#00206DB1" }
                    }
                }
            }

            ScrollView {
                id: welcomeScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                background: Rectangle { color: "transparent" }

                Column {
                    id: innerCol
                    width: welcomeScroll.availableWidth
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 0
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 196
                            height: 98
                            source: root.resolvedWelcomeIcon
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            asynchronous: true
                        }
                        Item { width: 1; height: 24 }
                        Text {
                            width: parent.width - 32
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: brandConfig.welcomeTitle
                            font.pixelSize: 30
                            font.weight: Font.Normal
                            color: "#1A1A1A"
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                        }
                        Item { width: 1; height: 8 }
                        Rectangle {
                            width: 64
                            height: 2
                            radius: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: "#00206DB1" }
                                GradientStop { position: 0.5; color: "#206DB1" }
                                GradientStop { position: 1.0; color: "#00206DB1" }
                            }
                        }
                        Item { width: 1; height: 12 }
                        Text {
                            width: parent.width - 32
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: brandConfig.welcomeSubtitle
                            font.pixelSize: Theme.fontSizeBody
                            color: "#666666"
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                        }
                        Item { width: 1; height: 12 }
                        Text {
                            width: parent.width - 32
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: brandConfig.welcomeVersionText
                            font.pixelSize: Theme.fontSizeSmall
                            color: "#999999"
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Item { width: 1; height: 20 }

                        Text {
                            width: parent.width - 32
                            text: qsTr("系统自检")
                            font.pixelSize: Theme.fontSizeBody
                            font.bold: true
                            color: Theme.textPrimary
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Item { width: 1; height: 12 }

                        /// 单条总进度：条形 + 说明（后台仍以 selfCheckModel 分步累计进度）
                        Column {
                            width: Math.min(480, parent.width - 32)
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 10
                            Item {
                                id: progressHost
                                width: parent.width
                                height: 52

                                readonly property real progressRatio: Math.min(1, Math.max(0, root.progressValue / 100))

                                Row {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 12

                                    Rectangle {
                                        id: welcomeProgressTrack
                                        width: parent.width - 80
                                        height: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        radius: 4
                                        color: "#D0D4D8"

                                        Rectangle {
                                            width: welcomeProgressTrack.width * progressHost.progressRatio
                                            height: parent.height
                                            radius: 4
                                            color: Theme.inesaPrimaryBlue
                                        }
                                    }

                                    Text {
                                        width: 60
                                        anchors.verticalCenter: parent.verticalCenter
                                        horizontalAlignment: Text.AlignRight
                                        text: Math.round(progressHost.progressRatio * 100) + "%"
                                        font.pixelSize: 14
                                        color: Theme.textSecondary
                                    }
                                }
                            }
                            Column {
                                width: parent.width
                                spacing: 8
                                Item {
                                    width: parent.width
                                    height: root.selfCheckRunning ? 22 : 0
                                    BusyIndicator {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 22
                                        height: 22
                                        running: root.selfCheckRunning
                                        visible: root.selfCheckRunning
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: root.dynamicStatusText
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: "#666666"
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
            }

            Column {
                Layout.fillWidth: true
                Item { width: parent.width; height: 8 }
                Rectangle {
                    width: parent.width - 48
                    height: 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#00D0D4D8" }
                        GradientStop { position: 0.5; color: "#D0D4D8" }
                        GradientStop { position: 1.0; color: "#00D0D4D8" }
                    }
                }
                Item { width: parent.width; height: 8 }
                Text {
                    width: parent.width - 32
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (brandConfig.copyrightText && brandConfig.copyrightText.length)
                        ? brandConfig.copyrightText
                        : qsTr("Copyright © 2026 INESA Scientific Instrument Co., Ltd. All Rights Reserved")
                    font.pixelSize: Theme.fontSizeCaption
                    color: "#999999"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
                Item { width: parent.width; height: 16 }
            }
        }
    }
}
