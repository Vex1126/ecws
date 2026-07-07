import qtbase
import ec.PrimaryUI 1.0

/**
 * 删除设备确认弹框 — 基于 qtbase TipsDialog 统一样式。
 */
TipsDialog {
    id: root

    title: qsTr("提醒")
    type: "warning"
    showCancel: true
    confirmText: qsTr("确认")
    cancelText: qsTr("取消")
    dialogWidth: 480
}
