import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    // 存库用稳定 id；文案 qsTr 随语言切换
    readonly property var _themeIds: ["light", "dark", "system"]
    readonly property var _themeLabels: [qsTr("浅色"), qsTr("深色"), qsTr("跟随系统")]
    readonly property var _langOptions: [qsTr("简体中文"), qsTr("English")]

    property string themeId: "light"
    property string language: qsTr("简体中文")
    property string fontFamily: "Microsoft YaHei"
    property int fontSize: 14

    readonly property string _mod: "interface"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        var rawTheme = s["interface.theme"] || "light"
        if (rawTheme === "浅色") rawTheme = "light"
        else if (rawTheme === "深色") rawTheme = "dark"
        else if (rawTheme === "跟随系统") rawTheme = "system"
        themeId = _themeIds.indexOf(rawTheme) >= 0 ? rawTheme : "light"
        var loc = (s["interface.ui_locale"] || "").trim()
        if (loc !== "" && typeof appI18n !== "undefined" && appI18n)
            language = appI18n.uiLanguageDisplayForLocale(loc)
        else
            language = s["interface.language"] || qsTr("简体中文")
        fontFamily = s["interface.font_family"] || "Microsoft YaHei"
        fontSize = parseInt(s["interface.font_size"] || "14") || 14
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("interface.theme", themeId)
        if (typeof appI18n !== "undefined" && appI18n) {
            var code = appI18n.localeCodeFromDisplay(languageForLocale())
            databaseManager.setSetting("interface.ui_locale", code)
            databaseManager.setSetting("interface.language", appI18n.uiLanguageDisplayForLocale(code))
        } else {
            databaseManager.setSetting("interface.language", language)
        }
        databaseManager.setSetting("interface.font_family", fontFamily)
        databaseManager.setSetting("interface.font_size", String(fontSize))
        return true
    }

    /// 与 AppI18n / DB 对齐的语言文案（简体中文 / English）
    function languageForLocale() {
        var i = _langOptions.indexOf(language)
        if (i === 1) return "English"
        return "简体中文"
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: qsTr("界面设置")
            font.pixelSize: Theme.fontSizeH3
            font.bold: true
            color: Theme.textPrimary
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            Text {
                Layout.fillWidth: true
                text: qsTr("外观")
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            FormComboBox {
                Layout.fillWidth: true
                label: qsTr("界面主题")
                model: root._themeLabels
                currentIndex: Math.max(0, root._themeIds.indexOf(root.themeId))
                textRole: ""
                onActivated: function(idx) {
                    root.themeId = root._themeIds[idx]
                }
            }

            FormComboBox {
                Layout.fillWidth: true
                label: qsTr("语言")
                model: root._langOptions
                currentIndex: Math.max(0, root._langOptions.indexOf(root.language))
                textRole: ""
                onActivated: function(idx) {
                    root.language = root._langOptions[idx]
                    if (typeof appI18n !== "undefined" && appI18n)
                        appI18n.setUiLanguage(root.languageForLocale())
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: qsTr("字体")
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            FormComboBox {
                Layout.fillWidth: true
                label: qsTr("字体")
                model: ["Microsoft YaHei", "SimSun", "SimHei", "Arial"]
                currentIndex: Math.max(0, ["Microsoft YaHei", "SimSun", "SimHei", "Arial"].indexOf(root.fontFamily))
                textRole: ""
                onActivated: function(idx) {
                    root.fontFamily = ["Microsoft YaHei", "SimSun", "SimHei", "Arial"][idx]
                }
            }

            FormComboBox {
                Layout.fillWidth: true
                label: qsTr("字体大小")
                model: ["12", "14", "16", "18"]
                currentIndex: Math.max(0, ["12", "14", "16", "18"].indexOf(String(root.fontSize)))
                textRole: ""
                onActivated: function(idx) {
                    root.fontSize = parseInt(["12", "14", "16", "18"][idx])
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingXL
            spacing: Theme.spacingM

            IconButton {
                iconName: "refresh"
                text: qsTr("恢复默认")
                backgroundColor: "#757575"
                onClicked: {
                    if (typeof databaseManager !== "undefined" && databaseManager)
                        databaseManager.removeSettingsByModule(root._mod)
                    loadFromDb()
                }
            }
            Item { Layout.fillWidth: true }
            FigmaButton {
                text: qsTr("取消")
                onClicked: loadFromDb()
            }
            IconButton {
                iconName: "save"
                text: qsTr("应用设置")
                onClicked: {
                    if (saveToDb()) loadFromDb()
                }
            }
        }
    }
}
