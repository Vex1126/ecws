import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

/**
 * 帮助 PDF 预览 — 样式对齐 experiments_seq/MainView 与 EsSequenceListPanel
 */
Item {
    id: root

    property string panelTitle: ""
    property string pdfFileName: ""
    property string pdfResourceUrl: ""

    readonly property color _textPrimary: "#1D2129"
    readonly property color _textSecondary: "#86909C"
    readonly property color _border: "#E8E8E8"
    readonly property color _panelBg: "#FFFFFF"
    readonly property color _canvasBg: "#F5F5F5"
    readonly property color _hoverBg: "#F5F5F5"
    readonly property color _selectedBg: "#1A206DB1"
    readonly property color _selectedBorder: Theme.inesaPrimaryBlue

    readonly property bool _hasPdfiumController: typeof helpPdfiumController !== "undefined"
                                               && helpPdfiumController !== null
    readonly property bool _pdfiumReady: helpPdfiumAvailable === true
    readonly property bool _showPdfViewer: _pdfiumReady && _hasPdfiumController && pdfResourceUrl.length > 0
    readonly property int _totalPageCount: helpPdfPageModel ? helpPdfPageModel.count : 0

    property bool sidebarVisible: false
    property bool chapterPanelActive: false
    property int currentPage: 1
    property real zoomFactor: 1.0
    property var chapterEntries: []
    property bool editingPageInput: false

    readonly property int minPageRenderWidth: 380
    readonly property real minZoomFactor: 0.5
    readonly property real maxZoomFactor: 2.5
    readonly property int pageRenderWidth: Math.max(minPageRenderWidth, Math.round(pdfViewport.width * zoomFactor))

    function clampPage(pageNumber) {
        if (_totalPageCount <= 0)
            return 1
        return Math.max(1, Math.min(pageNumber, _totalPageCount))
    }

    function goToPage(pageNumber) {
        if (_totalPageCount <= 0)
            return
        var index = clampPage(pageNumber) - 1
        currentPage = index + 1
        pdfListView.positionViewAtIndex(index, ListView.Beginning)
    }

    function jumpToInputPage(rawText) {
        if (_totalPageCount <= 0)
            return
        var rawSource = rawText === undefined ? pageJumpInput.text : rawText
        var raw = rawSource === undefined ? "" : String(rawSource).trim()
        if (raw.length === 0) {
            pageJumpInput.text = String(root.currentPage)
            return
        }
        var page = parseInt(raw, 10)
        if (isNaN(page)) {
            pageJumpInput.text = String(root.currentPage)
            return
        }
        root.goToPage(page)
    }

    function updateCurrentPageFromViewport() {
        if (_totalPageCount <= 0)
            return
        var probeY = pdfListView.contentY + Math.max(0, Math.floor(pdfListView.height * 0.25))
        var idx = pdfListView.indexAt(12, probeY)
        if (idx >= 0)
            currentPage = idx + 1
    }

    onCurrentPageChanged: {
        if (!root.editingPageInput)
            pageJumpInput.text = String(root.currentPage)
    }

    function rebuildChapterEntries() {
        var entries = []
        if (_totalPageCount <= 0) {
            chapterEntries = entries
            return
        }
        var step = Math.max(1, Math.ceil(_totalPageCount / 12))
        var chapterNo = 1
        for (var page = 1; page <= _totalPageCount; page += step) {
            entries.push({ title: qsTr("章节 %1").arg(chapterNo), page: page })
            chapterNo += 1
        }
        if (entries.length > 0 && entries[entries.length - 1].page !== _totalPageCount) {
            entries.push({ title: qsTr("章节 %1").arg(chapterNo), page: _totalPageCount })
        }
        chapterEntries = entries
    }

    function zoomIn() {
        zoomFactor = Math.min(maxZoomFactor, zoomFactor + 0.1)
    }

    function zoomOut() {
        zoomFactor = Math.max(minZoomFactor, zoomFactor - 0.1)
    }

    onVisibleChanged: {
        if (visible && _showPdfViewer)
            helpPdfiumController.reloadFromQrc(pdfResourceUrl)
    }
    onPdfResourceUrlChanged: {
        if (visible && _showPdfViewer)
            helpPdfiumController.reloadFromQrc(pdfResourceUrl)
    }

    Component.onCompleted: rebuildChapterEntries()

    Connections {
        target: helpPdfPageModel
        function onCountChanged() {
            root.currentPage = root.clampPage(root.currentPage)
            root.rebuildChapterEntries()
        }
    }

    component IconToolBtn: Rectangle {
        id: iconBtnRoot
        property string icon: ""
        property string label: ""
        property bool enabled: true
        property color iconColor: root._textPrimary
        signal clicked()

        implicitWidth: 32
        implicitHeight: 32
        radius: 8
        opacity: enabled ? 1.0 : 0.35
        color: enabled && iconBtnMouse.containsMouse ? root._hoverBg : "transparent"

        SVG {
            visible: icon.length > 0
            anchors.centerIn: parent
            width: 16
            height: 16
            iconName: iconBtnRoot.icon
            iconColor: iconBtnRoot.iconColor
            strokeWidth: 1.5
        }
        Label {
            visible: label.length > 0 && icon.length === 0
            anchors.centerIn: parent
            text: label
            font.pixelSize: 16
            font.weight: Font.Medium
            color: iconBtnRoot.iconColor
        }
        MouseArea {
            id: iconBtnMouse
            anchors.fill: parent
            enabled: iconBtnRoot.enabled
            hoverEnabled: iconBtnRoot.enabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: iconBtnRoot.clicked()
        }
    }

    component SegTab: Rectangle {
        property string text: ""
        property bool active: false
        signal triggered()

        implicitHeight: 28
        implicitWidth: segLabel.implicitWidth + 20
        radius: 6
        color: active ? root._selectedBg : (segMouse.containsMouse ? root._hoverBg : "transparent")
        border.width: 1
        border.color: active ? root._selectedBorder : root._border

        Label {
            id: segLabel
            anchors.centerIn: parent
            text: parent.text
            font.pixelSize: 12
            font.weight: active ? Font.Medium : Font.Normal
            color: active ? root._selectedBorder : root._textSecondary
        }
        MouseArea {
            id: segMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.triggered()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        Label {
            Layout.fillWidth: true
            text: root.panelTitle
            font.pixelSize: 15
            font.weight: Font.Medium
            color: root._textPrimary
            visible: root.panelTitle.length > 0
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 640
            Layout.minimumHeight: 420
            radius: 8
            color: root._panelBg
            border.width: 1
            border.color: root._border
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 16
                visible: !_showPdfViewer

                SVG {
                    Layout.alignment: Qt.AlignHCenter
                    width: 48
                    height: 48
                    iconName: "file"
                    iconColor: root._textSecondary
                    opacity: 0.35
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("PDF 文件：%1").arg(root.pdfFileName)
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: root._textPrimary
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: _pdfiumReady
                          ? qsTr("PDF 预览不可用：请检查 report 目录下文件是否存在。")
                          : qsTr("桌面端 PDF 预览组件待接入；若文件不存在或加载异常，请检查资源路径。")
                    font.pixelSize: 13
                    color: root._textSecondary
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                visible: _showPdfViewer

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    IconToolBtn {
                        icon: "menu"
                        iconColor: sidebarVisible ? root._selectedBorder : root._textSecondary
                        onClicked: root.sidebarVisible = !root.sidebarVisible
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Label {
                            Layout.fillWidth: true
                            text: root.pdfFileName
                            font.pixelSize: 15
                            font.weight: Font.Medium
                            color: root._textPrimary
                            elide: Text.ElideRight
                        }
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("第 %1 / %2 页").arg(root.currentPage).arg(root._totalPageCount)
                            font.pixelSize: 12
                            color: root._textSecondary
                        }
                    }

                    IconToolBtn {
                        icon: "chevronLeft"
                        enabled: root.currentPage > 1
                        onClicked: root.goToPage(root.currentPage - 1)
                    }
                    IconToolBtn {
                        icon: "chevronRight"
                        enabled: root.currentPage < root._totalPageCount
                        onClicked: root.goToPage(root.currentPage + 1)
                    }

                    TextField {
                        id: pageJumpInput
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 32
                        text: root._totalPageCount > 0 ? String(root.currentPage) : ""
                        placeholderText: qsTr("页")
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: 13
                        color: root._textPrimary
                        selectByMouse: true
                        inputMethodHints: Qt.ImhDigitsOnly
                        validator: IntValidator { bottom: 1; top: Math.max(1, root._totalPageCount) }
                        background: Rectangle {
                            radius: 8
                            color: "#FFFFFF"
                            border.width: 1
                            border.color: pageJumpInput.activeFocus ? root._selectedBorder : root._border
                        }
                        onPressed: root.editingPageInput = true
                        onActiveFocusChanged: if (!activeFocus) root.editingPageInput = false
                        onAccepted: {
                            root.editingPageInput = false
                            root.jumpToInputPage()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: jumpBtnRow.implicitWidth + 20
                        Layout.preferredHeight: 32
                        radius: 8
                        color: jumpMouse.containsMouse ? "#1A5A93" : Theme.inesaPrimaryBlue
                        opacity: root._totalPageCount > 0 ? 1.0 : 0.4

                        Row {
                            id: jumpBtnRow
                            anchors.centerIn: parent
                            spacing: 6
                            SVG {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                iconName: "search"
                                iconColor: "#FFFFFF"
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("跳转")
                                font.pixelSize: 13
                                color: "#FFFFFF"
                            }
                        }
                        MouseArea {
                            id: jumpMouse
                            anchors.fill: parent
                            enabled: root._totalPageCount > 0
                            hoverEnabled: enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                root.editingPageInput = false
                                root.jumpToInputPage()
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 24
                        color: root._border
                    }

                    IconToolBtn {
                        label: "−"
                        enabled: root.zoomFactor > root.minZoomFactor
                        onClicked: root.zoomOut()
                    }
                    Label {
                        text: qsTr("%1%").arg(Math.round(root.zoomFactor * 100))
                        font.pixelSize: 12
                        color: root._textSecondary
                        Layout.preferredWidth: 40
                        horizontalAlignment: Text.AlignHCenter
                    }
                    IconToolBtn {
                        icon: "plus"
                        iconColor: Theme.inesaPrimaryBlue
                        enabled: root.zoomFactor < root.maxZoomFactor
                        onClicked: root.zoomIn()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: root._border
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    Rectangle {
                        visible: root.sidebarVisible
                        Layout.preferredWidth: 220
                        Layout.fillHeight: true
                        radius: 8
                        color: root._canvasBg
                        border.width: 1
                        border.color: root._border

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                SegTab {
                                    text: qsTr("缩略图")
                                    active: !root.chapterPanelActive
                                    onTriggered: root.chapterPanelActive = false
                                }
                                SegTab {
                                    text: qsTr("章节")
                                    active: root.chapterPanelActive
                                    onTriggered: root.chapterPanelActive = true
                                }
                                Item { Layout.fillWidth: true }
                            }

                            Loader {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                sourceComponent: root.chapterPanelActive ? chapterSidebarComp : thumbnailSidebarComp
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 8
                        color: root._canvasBg
                        border.width: 1
                        border.color: root._border
                        clip: true

                        Flickable {
                            id: pdfViewport
                            anchors.fill: parent
                            anchors.margins: 8
                            clip: true
                            contentWidth: Math.max(width, root.pageRenderWidth)
                            contentHeight: height
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.StopAtBounds

                            ListView {
                                id: pdfListView
                                x: root.pageRenderWidth > pdfViewport.width
                                   ? 0
                                   : Math.round((pdfViewport.width - root.pageRenderWidth) / 2)
                                y: 0
                                width: root.pageRenderWidth
                                height: pdfViewport.height
                                spacing: 16
                                model: helpPdfPageModel
                                cacheBuffer: 600
                                clip: true
                                onContentYChanged: root.updateCurrentPageFromViewport()

                                delegate: Item {
                                    width: pdfListView.width
                                    height: Math.max(pageImg.implicitHeight > 0 ? pageImg.implicitHeight + 32 : 420, 140)

                                    Label {
                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        text: qsTr("第 %1 页").arg(model.pageIndex + 1)
                                        font.pixelSize: 12
                                        color: root._textSecondary
                                    }

                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.topMargin: 22
                                        anchors.left: parent.left
                                        width: parent.width
                                        height: pageImg.implicitHeight > 0 ? pageImg.implicitHeight : 400
                                        radius: 4
                                        color: "#FFFFFF"
                                        border.width: 1
                                        border.color: root._border

                                        PdfPagePaintItem {
                                            id: pageImg
                                            anchors.fill: parent
                                            anchors.margins: 1
                                            pageIndex: model.pageIndex
                                            renderWidth: Math.max(root.minPageRenderWidth,
                                                                  Math.round(pdfListView.width * Screen.devicePixelRatio))
                                        }
                                    }
                                }
                            }
                        }

                        BusyIndicator {
                            anchors.centerIn: parent
                            running: _showPdfViewer && helpPdfiumController.pageCount === 0 && helpPdfiumController.loadError === ""
                            visible: running
                        }

                        Label {
                            anchors.centerIn: parent
                            width: parent.width - 48
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            visible: _showPdfViewer && helpPdfiumController.loadError !== ""
                            text: _showPdfViewer ? helpPdfiumController.loadError : ""
                            font.pixelSize: 14
                            color: root._textSecondary
                        }
                    }
                }
            }
        }
    }

    Component {
        id: thumbnailSidebarComp
        ListView {
            id: thumbnailListView
            anchors.fill: parent
            spacing: 8
            model: helpPdfPageModel
            cacheBuffer: 300
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: Rectangle {
                width: thumbnailListView.width
                height: thumbImage.implicitHeight + 28
                radius: 8
                property bool isCurrent: (model.pageIndex + 1) === root.currentPage
                color: isCurrent ? root._selectedBg : (thumbMouse.containsMouse ? "#0D206DB1" : "#33F5F5F5")
                border.width: 1
                border.color: isCurrent ? root._selectedBorder : root._border

                Label {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.topMargin: 6
                    text: model.pageIndex + 1
                    font.pixelSize: 11
                    color: isCurrent ? root._selectedBorder : root._textSecondary
                }

                PdfPagePaintItem {
                    id: thumbImage
                    anchors.top: parent.top
                    anchors.topMargin: 22
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 16
                    pageIndex: model.pageIndex
                    renderWidth: 160
                }

                MouseArea {
                    id: thumbMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToPage(model.pageIndex + 1)
                }
            }
        }
    }

    Component {
        id: chapterSidebarComp
        ListView {
            id: chapterListView
            anchors.fill: parent
            spacing: 6
            model: root.chapterEntries
            cacheBuffer: 120
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: Rectangle {
                width: chapterListView.width
                height: 36
                radius: 8
                property bool isCurrent: modelData.page === root.currentPage
                color: isCurrent ? root._selectedBg : (chapterMouse.containsMouse ? "#0D206DB1" : "#33F5F5F5")
                border.width: 1
                border.color: isCurrent ? root._selectedBorder : root._border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 6

                    Label {
                        Layout.fillWidth: true
                        text: modelData.title
                        font.pixelSize: 13
                        font.weight: isCurrent ? Font.Medium : Font.Normal
                        color: isCurrent ? root._textPrimary : root._textSecondary
                        elide: Text.ElideRight
                    }
                    Label {
                        text: qsTr("P%1").arg(modelData.page)
                        font.pixelSize: 11
                        color: isCurrent ? root._selectedBorder : root._textSecondary
                    }
                }

                MouseArea {
                    id: chapterMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToPage(modelData.page)
                }
            }
        }
    }
}
