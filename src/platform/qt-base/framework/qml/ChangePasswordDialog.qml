import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

DialogWindow {
    id: root
    title: mandatory ? qsTr("请修改密码") : qsTr("修改密码")
    dialogWidth: 440
    dialogHeight: mandatory ? 380 : 400
    showCancelButton: !mandatory
    showHeaderCloseButton: !mandatory
    closeOnConfirm: false
    closePolicy: mandatory ? Popup.NoAutoClose : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)

    property bool mandatory: false

    property string oldPassword: ""
    property string newPassword: ""
    property string confirmPassword: ""
    property string errorText: ""

    signal passwordChangeSucceeded()

    function clearFields() {
        oldPassword = ""
        newPassword = ""
        confirmPassword = ""
        errorText = ""
    }

    onOpened: clearFields()

    onConfirmed: {
        errorText = ""
        if (newPassword.length < 1) {
            errorText = qsTr("请输入新密码")
            return
        }
        if (newPassword !== confirmPassword) {
            errorText = qsTr("两次输入的新密码不一致")
            return
        }
        if (typeof userBackend === "undefined" || !userBackend) {
            errorText = qsTr("用户权限服务未就绪")
            return
        }
        if (!userBackend.changeOwnPassword(oldPassword, newPassword)) {
            errorText = userBackend.lastError && userBackend.lastError.length
                ? userBackend.lastError
                : qsTr("修改失败，请确认原密码正确")
            return
        }
        root.passwordChangeSucceeded()
        root.close()
    }

    Flickable {
        id: pwdFlick
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: formColumn.implicitHeight + Theme.spacingM
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

        Column {
            id: formColumn
            width: pwdFlick.width
            spacing: Theme.spacingM

            Text {
                visible: root.mandatory
                width: parent.width
                text: qsTr("根据安全策略，您需要修改初始密码或管理员重置后的密码后才能继续使用系统。")
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
            }

            Text {
                visible: root.errorText.length > 0
                width: parent.width
                text: root.errorText
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.errorColor
                wrapMode: Text.WordWrap
            }

            FormTextField {
                width: parent.width
                label: qsTr("当前密码")
                placeholderText: qsTr("请输入当前密码")
                echoMode: TextInput.Password
                text: root.oldPassword
                onTextChanged: root.oldPassword = text
            }

            FormTextField {
                width: parent.width
                label: qsTr("新密码")
                placeholderText: qsTr("请输入新密码")
                echoMode: TextInput.Password
                text: root.newPassword
                onTextChanged: root.newPassword = text
            }

            FormTextField {
                width: parent.width
                label: qsTr("确认新密码")
                placeholderText: qsTr("请再次输入新密码")
                echoMode: TextInput.Password
                text: root.confirmPassword
                onTextChanged: root.confirmPassword = text
            }
        }
    }
}
