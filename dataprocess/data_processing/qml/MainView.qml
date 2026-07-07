import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.DataProcessing 1.0

Item {
    id: root

    signal backRequested()
    property var pages: []
    property string activePageId: ""
    property string toastText: ""
    property var graphTools: [
        { id: "overlay-stack", label: qsTr("增加层叠文件") },
        { id: "overlay-parallel", label: qsTr("增加平行文件") },
        { id: "zoom", label: qsTr("局部放大") },
        { id: "manual", label: qsTr("手动结果") },
        { id: "peak", label: qsTr("峰型定义") },
        { id: "options", label: qsTr("图形选项") },
        { id: "bg", label: qsTr("背景颜色") },
        { id: "font", label: qsTr("字体") },
        { id: "copy", label: qsTr("复制到新页面") },
        { id: "refresh", label: qsTr("刷新") }
    ]
    property var procTools: [
        { id: "smooth", label: qsTr("平滑") },
        { id: "derivative", label: qsTr("求导") },
        { id: "integral", label: qsTr("积分") },
        { id: "semi", label: qsTr("半积分/半求导") },
        { id: "baseline", label: qsTr("基线修正") }
    ]

    function flash(message) {
        toastText = message
        toastTimer.restart()
    }

    function activePage() {
        for (var i = 0; i < pages.length; ++i) {
            if (pages[i].id === activePageId)
                return pages[i]
        }
        return null
    }

    function activeFileIds() {
        var out = {}
        for (var i = 0; i < pages.length; ++i)
            out[pages[i].fileId] = true
        return out
    }

    function newPage(file) {
        var ds = DataProcessingService.buildDataset(file)
        return {
            id: "page-" + Date.now() + "-" + Math.floor(Math.random() * 10000),
            title: file.name,
            fileId: file.id,
            overlays: [],
            parallelFiles: [],
            processing: [],
            peakDef: null,
            manualResults: [],
            options: { grid: true, markers: false, lineWidth: 1.8, legend: true },
            bg: "card",
            fontSize: DpTypography.defaultPlotFont,
            zoom: false,
            infoTab: ds.type === "IE" || ds.type === "It" ? "results" : "results"
        }
    }

    function openFile(file) {
        for (var i = 0; i < pages.length; ++i) {
            if (pages[i].fileId === file.id) {
                activePageId = pages[i].id
                return
            }
        }
        var next = pages.slice()
        var page = newPage(file)
        next.push(page)
        pages = next
        activePageId = page.id
    }

    function closePage(pageId) {
        var next = []
        for (var i = 0; i < pages.length; ++i) {
            if (pages[i].id !== pageId)
                next.push(pages[i])
        }
        pages = next
        if (activePageId === pageId)
            activePageId = next.length ? next[next.length - 1].id : ""
    }

    function patchPage(patch) {
        var current = activePage()
        if (!current)
            return
        var next = []
        for (var i = 0; i < pages.length; ++i) {
            var page = pages[i]
            if (page.id === current.id) {
                var copy = {}
                for (var key in page)
                    copy[key] = page[key]
                for (key in patch)
                    copy[key] = patch[key]
                next.push(copy)
            } else {
                next.push(page)
            }
        }
        pages = next
    }

    function addProcessing(step) {
        var page = activePage()
        if (!page)
            return
        var chain = page.processing.slice()
        step.id = "proc-" + Date.now()
        chain.push(step)
        patchPage({ processing: chain })
        flash(qsTr("已应用「%1」").arg(step.label))
    }

    function removeProcessing(stepId) {
        var page = activePage()
        if (!page)
            return
        var chain = []
        for (var i = 0; i < page.processing.length; ++i) {
            if (page.processing[i].id !== stepId)
                chain.push(page.processing[i])
        }
        patchPage({ processing: chain })
    }

    function addOverlay(fileId) {
        var page = activePage()
        if (!page)
            return
        var overlays = page.overlays.slice()
        overlays.push({ fileId: fileId, color: DpTheme.overlayColors[overlays.length % DpTheme.overlayColors.length] })
        patchPage({ overlays: overlays })
        flash(qsTr("已增加层叠文件"))
    }

    function overlaySeries(page) {
        if (!page)
            return []
        var out = []
        for (var i = 0; i < page.overlays.length; ++i) {
            var ov = page.overlays[i]
            var file = DataProcessingService.fileById(ov.fileId)
            if (!file)
                continue
            var ds = DataProcessingService.buildDataset(file)
            out.push({ points: ds.points, color: ov.color })
        }
        return out
    }

    function datasetForPage(page) {
        var file = page ? DataProcessingService.fileById(page.fileId) : null
        return file ? DataProcessingService.buildDataset(file) : null
    }

    function displayedPoints(page, dataset) {
        if (!page || !dataset)
            return []
        return DataProcessingService.applyProcessing(dataset.points, page.processing)
    }

    function peaksForPage(page, displayed) {
        if (!page || !page.peakDef)
            return []
        return DataProcessingService.detectPeaks(displayed, page.peakDef.rangeMin, page.peakDef.rangeMax)
    }

    function openDialog(dialogId) {
        var page = activePage()
        if (!page)
            return
        settingsDialog.dialogId = dialogId
        settingsDialog.page = page
        settingsDialog.currentFileId = page.fileId
        settingsDialog.dataset = datasetForPage(page)
        settingsDialog.parallelSelection = page.parallelFiles.slice()
        settingsDialog.manualLabel = ""
        settingsDialog.manualValue = ""
        settingsDialog.selectedOverlayFile = ""
        settingsDialog.open()
    }

    function handleGraphTool(toolId) {
        var page = activePage()
        if (!page)
            return
        if (toolId === "zoom") {
            patchPage({ zoom: !page.zoom })
        } else if (toolId === "copy") {
            var clone = {}
            for (var key in page)
                clone[key] = page[key]
            clone.id = "page-" + Date.now() + "-copy"
            clone.title = page.title + qsTr(" (副本)")
            pages = pages.concat([clone])
            activePageId = clone.id
            flash(qsTr("已复制图形与数据到新页面"))
        } else if (toolId === "refresh") {
            patchPage({ processing: [], peakDef: null, overlays: [], parallelFiles: [] })
            flash(qsTr("已刷新，重置处理与叠加"))
        } else {
            openDialog(toolId)
        }
    }

    Timer {
        id: toastTimer
        interval: 2000
        onTriggered: root.toastText = ""
    }

    Rectangle {
        anchors.fill: parent
        color: DpTheme.background

        ColumnLayout {
            anchors.fill: parent
            spacing: DpMetrics.spacingNone

            DpPageHeader {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                onBackRequested: root.backRequested()
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: DpMetrics.spacingNone

                DpProjectTree {
                    Layout.preferredWidth: DpMetrics.sidebarWidth
                    Layout.fillHeight: true
                    activeFileIds: root.activeFileIds()
                    onFileActivated: function(file) { root.openFile(file) }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Rectangle {
                        anchors.fill: parent
                        color: DpTheme.background

                        Label {
                            anchors.centerIn: parent
                            visible: root.pages.length === 0
                            text: qsTr("暂无图形页面\n\n从左侧项目文件树中选择一个数据文件，对其执行数据处理并创建图形页面。")
                            horizontalAlignment: Text.AlignHCenter
                            color: DpTheme.textMuted
                            font.pixelSize: DpTypography.emptyState
                            lineHeight: 1.35
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            visible: root.pages.length > 0
                            spacing: DpMetrics.spacingNone

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: DpMetrics.pageTabHeight
                                color: DpTheme.card
                                Row {
                                    anchors.fill: parent
                                    Repeater {
                                        model: root.pages
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: Math.min(DpMetrics.pageTabMaxWidth, tabLabel.implicitWidth + DpMetrics.dialogFooterHeight)
                                            height: DpMetrics.pageTabHeight
                                            color: root.activePageId === modelData.id ? DpTheme.background : DpTheme.card
                                            border.color: DpTheme.border
                                            border.width: DpMetrics.borderWidth
                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: DpMetrics.spacingMd
                                                anchors.rightMargin: DpMetrics.spacingXs
                                                Label { text: "▦"; color: root.activePageId === modelData.id ? DpTheme.primary : DpTheme.textMuted; font.pixelSize: DpTypography.body }
                                                Label {
                                                    id: tabLabel
                                                    Layout.fillWidth: true
                                                    text: modelData.title
                                                    elide: Text.ElideRight
                                                    color: root.activePageId === modelData.id ? DpTheme.primary : DpTheme.textMuted
                                                    font.pixelSize: DpTypography.body
                                                }
                                                Label { text: "×"; color: DpTheme.textMuted; font.pixelSize: DpTypography.closeIcon }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: root.activePageId = modelData.id
                                                acceptedButtons: Qt.LeftButton
                                            }
                                            MouseArea {
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                width: DpMetrics.pageTabCloseWidth
                                                height: parent.height
                                                onClicked: root.closePage(modelData.id)
                                            }
                                        }
                                    }
                                }
                            }

                            DpToolbar {
                                Layout.fillWidth: true
                                label: qsTr("图形：")
                                tools: root.graphTools
                                activeTools: {
                                    var p = root.activePage()
                                    return p ? { "zoom": p.zoom, "overlay-parallel": p.parallelFiles.length > 0 } : {}
                                }
                                onToolTriggered: function(toolId) { root.handleGraphTool(toolId) }
                            }

                            DpToolbar {
                                Layout.fillWidth: true
                                label: qsTr("处理：")
                                tools: root.procTools
                                showTrailingActions: true
                                onToolTriggered: function(toolId) { root.openDialog(toolId) }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: chainFlow.implicitHeight + DpMetrics.spacingLg
                                visible: root.activePage() && root.activePage().processing.length > 0
                                color: DpTheme.chainBg
                                Flow {
                                    id: chainFlow
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: DpMetrics.spacingLg
                                    anchors.rightMargin: DpMetrics.spacingLg
                                    spacing: DpMetrics.spacingSm

                                    Label {
                                        text: qsTr("处理链：")
                                        color: DpTheme.textMuted
                                        font.pixelSize: DpTypography.caption
                                    }
                                    Repeater {
                                        model: root.activePage() ? root.activePage().processing : []
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: chipText.implicitWidth + DpMetrics.chipHorizontalPad
                                            height: DpMetrics.chipHeight
                                            radius: DpMetrics.radiusMd - 1
                                            color: DpTheme.card
                                            border.color: DpTheme.border
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: DpMetrics.spacingXs - 1
                                                Label { id: chipText; text: modelData.label; color: DpTheme.text; font.pixelSize: DpTypography.caption }
                                                Label { text: "×"; color: DpTheme.textMuted; font.pixelSize: DpTypography.caption }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: root.removeProcessing(modelData.id)
                                            }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: DpMetrics.spacingNone

                                DpChartArea {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    property var p: root.activePage()
                                    property var ds: root.datasetForPage(p)
                                    page: p
                                    baseFile: p ? DataProcessingService.fileById(p.fileId) : null
                                    dataset: ds
                                    displayedPoints: root.displayedPoints(p, ds)
                                    overlaySeries: root.overlaySeries(p)
                                    peaks: root.peaksForPage(p, root.displayedPoints(p, ds))
                                }

                                DpInfoPanel {
                                    Layout.preferredWidth: DpMetrics.infoPanelWidth
                                    Layout.fillHeight: true
                                    property var p: root.activePage()
                                    property var ds: root.datasetForPage(p)
                                    page: p
                                    file: p ? DataProcessingService.fileById(p.fileId) : null
                                    dataset: ds
                                    displayedPoints: root.displayedPoints(p, ds)
                                    peaks: root.peaksForPage(p, root.displayedPoints(p, ds))
                                    onTabChanged: function(tabId) { root.patchPage({ infoTab: tabId }) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    DpToast {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: DpMetrics.toastTopMargin
        text: root.toastText
    }

    DpSettingsDialog {
        id: settingsDialog
        anchors.centerIn: parent
        onProcessingRequested: function(step) { root.addProcessing(step) }
        onOverlayRequested: function(fileId) { root.addOverlay(fileId) }
        onParallelRequested: function(fileIds) { root.patchPage({ parallelFiles: fileIds }); root.flash(qsTr("已更新平行文件")) }
        onPagePatchRequested: function(patch) { root.patchPage(patch) }
        onManualResultRequested: function(row) {
            var p = root.activePage()
            var rows = p.manualResults.slice()
            rows.push(row)
            root.patchPage({ manualResults: rows, infoTab: "results" })
            root.flash(qsTr("已添加手动结果"))
        }
        onPeakRequested: function(peakDef) { root.patchPage({ peakDef: peakDef, infoTab: "results" }); root.flash(qsTr("已应用峰型定义")) }
        onMessageRequested: function(message) { root.flash(message) }
    }
}
