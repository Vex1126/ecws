import QtQuick.Controls
import qtbase

/**
 * 退出确认弹框 — 基于 qtbase TipsDialog 统一样式。
 * 保留旧 QRC 路径，供 qtbase Main.qml Loader 加载。
 */
TipsDialog {
    id: root

    property alias titleText: root.title
    property alias messageText: root.message
    property alias suppressReminderChecked: root.footerCheckboxChecked

    title: qsTr("提醒")
    message: qsTr("确定要全部退出吗？")
    type: ""
    showCancel: true
    confirmText: qsTr("确定")
    cancelText: qsTr("取消")
    showFooterCheckbox: true
    footerCheckboxText: qsTr("关闭提醒")
    dialogWidth: 480

    closePolicy: Popup.NoAutoClose

    function triggerCancel() {
        root.handleCancel()
    }
}
