import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

pragma ComponentBehavior: Bound

/**
 * Chrome 式主工作区标签条：同窗内拖放排序、插入指示；拖出判定见 tearBoundsItem（默认整条标题栏外即独立窗）。
 */
Item {
    id: root
    height: 36
    /// 可替换为外部队列；未指定时内部自挂空模型
    property var model: defaultModel
    ListModel { id: defaultModel }
    property int currentIndex: 0
    property var hostWindow: (typeof ApplicationWindow !== "undefined") ? ApplicationWindow.window : null
    /// 拖出判定区域：一般为整条顶部标题栏 Item；未设置时退回为整块客户区外沿（旧逻辑）
    property var tearBoundsItem: null

    /// 0..count，表示在若干标签「之前」虚线后插入
    property int dropInsertBefore: -1
    property int draggingIndex: -1

    signal tabActivated(int index)
    signal tabCloseRequested(int index)
    signal tabTearOffRequested(int index, real globalX, real globalY)

    function _insertIndexAt(lx) {
        var x = 0
        for (var i = 0; i < model.count; ++i) {
            var w = 120
            if (i < rptr.count) {
                var it = rptr.itemAt(i)
                if (it)
                    w = it.width
            }
            if (i === root.draggingIndex) {
                x += w
                continue
            }
            if (lx < x + w * 0.5)
                return i
            x += w
        }
        return model.count
    }

    function _applyMove() {
        var from = root.draggingIndex
        if (from < 0)
            return
        var to = root.dropInsertBefore
        if (to < 0)
            to = 0
        if (to > model.count)
            to = model.count
        if (to === from || to === from + 1)
            return
        /// 记录排序前当前选中项，move 后 ListModel 下标全变，必须重算 currentIndex
        var selPage = ""
        var selTitle = ""
        if (root.currentIndex >= 0 && root.currentIndex < model.count) {
            var sr = model.get(root.currentIndex)
            if (sr) {
                selPage = (sr.page !== undefined && sr.page !== null) ? String(sr.page) : ""
                selTitle = (sr.title !== undefined && sr.title !== null) ? String(sr.title) : ""
            }
        }
        if (from < to) {
            model.move(from, to - 1, 1)
        } else {
            model.move(from, to, 1)
        }
        for (var j = 0; j < model.count; ++j) {
            var r = model.get(j)
            if (!r)
                continue
            var rp = (r.page !== undefined && r.page !== null) ? String(r.page) : ""
            var rt = (r.title !== undefined && r.title !== null) ? String(r.title) : ""
            if (rp === selPage && rt === selTitle) {
                root.currentIndex = j
                break
            }
        }
    }

    Row {
        id: barRow
        height: parent.height
        leftPadding: 4
        spacing: 0

        Repeater {
            id: rptr
            model: root.model
            delegate: Item {
                id: tabItem
                width: Math.max(120, tLabel.contentWidth + 32 + 18)
                height: root.height
                z: (root.draggingIndex === index) ? 2 : 1
                opacity: (root.draggingIndex === index) ? 0.4 : 1.0
                required property int index
                required property string title
                property bool isActive: index === root.currentIndex
                property bool canClose: root.model.count > 1

                Rectangle {
                    visible: (root.dropInsertBefore === index) && (root.draggingIndex >= 0) && (root.draggingIndex !== index)
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 2
                    color: Theme.inesaPrimaryBlue
                }

                Rectangle {
                    anchors.fill: parent
                    color: isActive
                           ? Theme.inesaPrimaryBlue
                           : (hov.containsMouse ? "#E8EEF3" : "#C9D0D8")
                    border.width: isActive ? 0 : 1
                    border.color: isActive ? "transparent" : "#A8B0BA"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 2
                    spacing: 0
                    Text {
                        id: tLabel
                        text: title
                        elide: Text.ElideRight
                        font.pixelSize: Theme.fontSizeBody
                        font.bold: isActive
                        color: isActive ? "#ffffff" : Theme.textPrimary
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: canClose
                        text: "×"
                        color: isActive
                               ? (btnCloseM.containsMouse ? "#fff" : "#D0E4F5")
                               : (btnCloseM.containsMouse ? Theme.textPrimary : Theme.textSecondary)
                        width: 18
                        font.pixelSize: 14
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                MouseArea {
                    id: btnCloseM
                    z: 3
                    width: 18
                    height: parent.height
                    anchors.right: parent.right
                    hoverEnabled: true
                    visible: canClose
                    onClicked: root.tabCloseRequested(index)
                }

                MouseArea {
                    id: hov
                    anchors.left: parent.left
                    anchors.right: btnCloseM.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    property real pressX: 0
                    onPressed: {
                        if (pressedButtons & Qt.MiddleButton) {
                            if (canClose)
                                root.tabCloseRequested(index)
                            return
                        }
                        if (pressedButtons & Qt.LeftButton) {
                            root.currentIndex = index
                            root.tabActivated(index)
                            pressX = mouseX
                            root.draggingIndex = index
                            root.dropInsertBefore = -1
                        }
                    }
                    onPositionChanged: {
                        if (root.draggingIndex !== index)
                            return
                        if (!hov.pressed)
                            return
                        var pt = hov.mapToItem(barRow, hov.mouseX, hov.mouseY)
                        root.dropInsertBefore = root._insertIndexAt(pt.x)
                    }
                    onReleased: {
                        if (root.draggingIndex !== index)
                            return
                        var p = hov.mapToGlobal(Qt.point(hov.mouseX, hov.mouseY))
                        if (root.hostWindow && root._tear(p.x, p.y)) {
                            root.tabTearOffRequested(index, p.x, p.y)
                        } else if (root.dropInsertBefore >= 0) {
                            root._applyMove()
                        }
                        root.draggingIndex = -1
                        root.dropInsertBefore = -1
                    }
                }
            }
        }
    }

    function _tear(gx, gy) {
        if (!hostWindow)
            return false
        var pad = 4
        var bounds = tearBoundsItem
        if (bounds && bounds.width > 0 && bounds.height > 0) {
            /// 离开标题栏区域即拖出为独立窗（不必拖出整个主窗口）
            var btl = bounds.mapToGlobal(Qt.point(0, 0))
            var bbr = bounds.mapToGlobal(Qt.point(bounds.width, bounds.height))
            return gx < btl.x - pad || gx > bbr.x + pad || gy < btl.y - pad || gy > bbr.y + pad
        }
        var padWin = 48
        var ci = hostWindow.contentItem
        if (!ci)
            return false
        var tl = ci.mapToGlobal(Qt.point(0, 0))
        var br = ci.mapToGlobal(Qt.point(ci.width, ci.height))
        return gx < tl.x - padWin || gx > br.x + padWin || gy < tl.y - padWin || gy > br.y + padWin
    }

    implicitWidth: barRow.width
}
