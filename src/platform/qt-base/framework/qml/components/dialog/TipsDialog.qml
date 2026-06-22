import QtQuick
import QtQuick.Controls
import qtbase

/**
 * 公共提示弹框 — Popup 宿主，复用 TipsDialogPanel 视觉壳层。
 */
Popup {
    id: root

    property string title: qsTr("提醒")
    property string type: ""
    property string message: ""
    property string detailText: ""
    property bool showCancel: false
    property string confirmText: qsTr("确定")
    property string cancelText: qsTr("取消")
    property bool showTitleBar: true
    property bool showConfirmButton: true
    property bool showFooterCheckbox: false
    property string footerCheckboxText: ""
    property bool footerCheckboxChecked: false
    property int dialogWidth: 480

    signal confirmed()
    signal cancelled()

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    width: Math.min(dialogWidth, Overlay.overlay ? Overlay.overlay.width - 40 : dialogWidth)
    implicitHeight: panel.implicitHeight
    anchors.centerIn: Overlay.overlay

    Overlay.modal: Rectangle {
        color: "#59000000"
    }

    background: Item {}

    function showError(titleText, messageText, detail) {
        title = titleText
        type = "error"
        message = messageText
        detailText = detail || ""
        showCancel = false
        open()
    }

    function showWarning(titleText, messageText, detail) {
        title = titleText
        type = "warning"
        message = messageText
        detailText = detail || ""
        showCancel = false
        open()
    }

    function showConfirm(titleText, messageText, options) {
        title = titleText
        type = (options && options.type) ? options.type : "warning"
        message = messageText
        detailText = (options && options.detail) ? options.detail : ""
        showCancel = true
        confirmText = (options && options.confirmText) ? options.confirmText : qsTr("确认")
        cancelText = (options && options.cancelText) ? options.cancelText : qsTr("取消")
        open()
    }

    contentItem: TipsDialogPanel {
        id: panel
        layoutDialogWidth: root.width
        dialogWidth: root.dialogWidth
        title: root.title
        type: root.type
        message: root.message
        detailText: root.detailText
        showCancel: root.showCancel
        confirmText: root.confirmText
        cancelText: root.cancelText
        showTitleBar: root.showTitleBar
        showConfirmButton: root.showConfirmButton
        showFooterCheckbox: root.showFooterCheckbox
        footerCheckboxText: root.footerCheckboxText
        footerCheckboxChecked: root.footerCheckboxChecked

        onCloseClicked: root.handleCancel()
        onCancelClicked: root.handleCancel()
        onConfirmClicked: root.handleConfirm()
        onFooterCheckboxToggled: function(checked) { root.footerCheckboxChecked = checked }
    }

    function handleCancel() {
        cancelled()
        close()
    }

    function handleConfirm() {
        confirmed()
        close()
    }
}
