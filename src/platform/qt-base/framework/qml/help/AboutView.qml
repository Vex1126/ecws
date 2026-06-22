import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 帮助 · 关于：版本、公司信息与 Qt 开源许可说明
 */
Item {
    id: root
    anchors.fill: parent

    readonly property string appVersion: "0.01"
    readonly property string companyName: qsTr("上海仪电科学仪器股份有限公司")
    readonly property string electrochemistryPdfFileName: "电化学：第2版 (卡尔·H.哈曼) (Z-Library).pdf"

    function buildHelpPdfUrl(fileName) {
        var base = ""
        if (typeof msApplicationDirUrl !== "undefined" && msApplicationDirUrl !== null)
            base = String(msApplicationDirUrl)
        if (base.length === 0)
            return ""
        var normalized = base.replace(/\/$/, "") + "/report/" + String(fileName || "")
        if (/^file:\/\//.test(normalized))
            return normalized
        if (/^[A-Za-z]:\//.test(normalized))
            return "file:///" + normalized
        if (normalized.charAt(0) === "/")
            return "file://" + normalized
        return "file:///" + normalized
    }

    readonly property string electrochemistryPdfUrl: buildHelpPdfUrl(electrochemistryPdfFileName)

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceColor

        ScrollView {
            anchors.fill: parent
            anchors.margins: Theme.spacingXL
            clip: true

            ColumnLayout {
                width: root.width - Theme.spacingXL * 2
                spacing: Theme.spacingL

                Label {
                    text: qsTr("关于")
                    font.pixelSize: Theme.fontSizeH2
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr("软件版本") + ": " + appVersion
                    font.pixelSize: Theme.fontSizeBody
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr("公司") + ": " + companyName
                    font.pixelSize: Theme.fontSizeBody
                    color: Theme.textPrimary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.dividerColor
                    Layout.topMargin: Theme.spacingS
                    Layout.bottomMargin: Theme.spacingS
                }

                Label {
                    text: qsTr("Qt 开源版本与版权")
                    font.pixelSize: Theme.fontSizeH3
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr(
                        "本软件使用 Qt 开发框架的开源许可版本。"
                        + "Qt 及其标志是 The Qt Company Ltd. 在芬兰和／或其他国家的商标。"
                        + "Qt 源代码在开源许可证下提供，版权归 The Qt Company Ltd. 及贡献者所有。"
                        + "使用前请阅读 Qt 附带的 LICENSE 文件，并遵守相应开源许可证义务（如 LGPL/GPL 等，视您所获取的 Qt 发行版而定）。"
                        + "详情见 Qt 官方网站：https://www.qt.io/licensing"
                    )
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.dividerColor
                    Layout.topMargin: Theme.spacingS
                    Layout.bottomMargin: Theme.spacingS
                }

                Label {
                    text: qsTr("系统与帮助入口（V0.1）")
                    font.pixelSize: Theme.fontSizeH3
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr(
                        "系统管理：builtin:settings（系统设置）、builtin:user（用户管理）、builtin:audit（安全策略与审计）、builtin:log（日志管理）。"
                        + "\n帮助与支持：builtin:about（关于）、builtin:license（许可证管理）。"
                        + "\n接口点：系统配置服务、用户权限服务、审计日志服务。"
                    )
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.dividerColor
                    Layout.topMargin: Theme.spacingS
                    Layout.bottomMargin: Theme.spacingS
                }

                Label {
                    text: qsTr("参考资料")
                    font.pixelSize: Theme.fontSizeH3
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: qsTr("电化学教程（PDF）")
                    font.pixelSize: Theme.fontSizeBody
                    color: Theme.textSecondary
                    Layout.fillWidth: true
                }

                HelpPdfPanel {
                    Layout.fillWidth: true
                    panelTitle: ""
                    pdfFileName: root.electrochemistryPdfFileName
                    pdfResourceUrl: root.electrochemistryPdfUrl
                }
            }
        }
    }
}
