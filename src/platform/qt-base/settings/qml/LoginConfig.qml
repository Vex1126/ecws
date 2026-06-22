import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property int idleTimeoutMinutes: 10
    property string defaultPassword: "CHANGEME"

    readonly property string _mod: "login"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        idleTimeoutMinutes = parseInt(s["login.idle_timeout_minutes"] || "10") || 10
        defaultPassword = s["login.default_password"] || "CHANGEME"
        idleSpin.value = idleTimeoutMinutes
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("login.idle_timeout_minutes", String(idleTimeoutMinutes))
        databaseManager.setSetting("login.default_password", defaultPassword)
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "登录与安全"
            font.pixelSize: Theme.fontSizeH3
            font.bold: true
            color: Theme.textPrimary
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        Text {
            Layout.fillWidth: true
            text: "闲置超时后自动返回登录界面（分钟）。修改后重新登录或切换会话时生效。"
            font.pixelSize: Theme.fontSizeCaption
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM
            Label {
                text: "闲置自动锁屏/登出（分钟）"
                font.pixelSize: Theme.fontSizeBody
                color: Theme.textPrimary
            }
            FigmaSpinBox {
                id: idleSpin
                from: 1
                to: 24 * 60
                value: root.idleTimeoutMinutes
                onValueChanged: if (value !== root.idleTimeoutMinutes) root.idleTimeoutMinutes = value
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingM
            text: "管理员「重置密码」时写入的初始密码（用户首次登录或重置后须自行修改）。"
            font.pixelSize: Theme.fontSizeCaption
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        FormTextField {
            Layout.fillWidth: true
            label: "默认初始密码"
            placeholderText: "CHANGEME"
            text: root.defaultPassword
            onTextChanged: root.defaultPassword = text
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
                text: "恢复默认"
                backgroundColor: "#757575"
                onClicked: {
                    if (typeof databaseManager !== "undefined" && databaseManager)
                        databaseManager.removeSettingsByModule(root._mod)
                    loadFromDb()
                }
            }
            Item { Layout.fillWidth: true }
            FigmaButton {
                text: "取消"
                onClicked: loadFromDb()
            }
            IconButton {
                iconName: "save"
                text: "应用设置"
                onClicked: {
                    if (saveToDb()) loadFromDb()
                }
            }
        }
    }
}
