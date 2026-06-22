import QtQuick 2.15
import QtQuick.Controls 2.15

// 贴底轻量条，短时自动消失，可选「操作」
// 当当前条仍显示时再次 show()，内容进入队列，上一条结束后再播下一条
Item {
    id: root
    // 建议 anchors.fill: 某容器，内部在底部显隐浮层

    property color surfaceColor: "#2a2a2a"
    property color textColor: "#ffffff"
    property color borderColor: "#3a3a3a"
    property color actionColor: "#206DB1"
    property int margin: 16
    property int displayMs: 3200

    property var _queue: []
    // 已入队、尚未上屏的条数（当前正在显示的不计）
    property int queueLength: 0
    property string _message: ""
    property string _actionLabel: ""
    property var _onAction: null
    property bool _visible: false

    function pendingCount() {
        return _queue ? _queue.length : 0
    }
    function clearQueue() {
        _queue = []
        queueLength = 0
    }

    function _bumpQueueLen() {
        queueLength = _queue ? _queue.length : 0
    }

    function _loadRec(rec) {
        _message = rec.message
        _actionLabel = rec.actionLabel || ""
        _onAction = rec.onAction || null
        _visible = _message.length > 0
        if (_visible)
            dismissTimer.restart()
        _bumpQueueLen()
    }

    function _goNext() {
        dismissTimer.stop()
        if (_queue && _queue.length > 0) {
            _loadRec(_queue.shift())
        } else {
            _visible = false
            _bumpQueueLen()
        }
    }

    function show(message, actionLabel, onAction) {
        var m = message || ""
        if (m.length === 0) {
            dismissTimer.stop()
            _visible = false
            return
        }
        var rec = { message: m, actionLabel: actionLabel || "", onAction: onAction }
        if (root._visible) {
            root._queue.push(rec)
            _bumpQueueLen()
        } else {
            _loadRec(rec)
        }
    }

    Timer {
        id: dismissTimer
        interval: root.displayMs
        repeat: false
        onTriggered: root._goNext()
    }

    Rectangle {
        id: box
        visible: root._visible
        z: 10
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: root.margin
        }
        width: Math.min(480, parent.width - 2 * root.margin)
        height: barRow.height + 20
        radius: 6
        color: root.surfaceColor
        border.color: root.borderColor
        border.width: 1

        Row {
            id: barRow
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                topMargin: 10
            }
            anchors.margins: 12
            spacing: 12
            width: parent.width

            Text {
                text: root._message
                color: root.textColor
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                width: Math.max(0, parent.width - (actBtn.visible ? (actBtn.width + 12) : 0))
            }

            Button {
                id: actBtn
                visible: root._actionLabel.length > 0
                text: root._actionLabel
                flat: true
                contentItem: Text {
                    text: actBtn.text
                    color: root.actionColor
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
                background: Item {}
                onClicked: {
                    if (root._onAction)
                        root._onAction()
                    root._goNext()
                }
            }
        }
    }
}
