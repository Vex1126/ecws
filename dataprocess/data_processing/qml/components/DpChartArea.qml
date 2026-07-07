import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.DataProcessing 1.0

Item {
    id: root

    property var page: null
    property var baseFile: null
    property var dataset: null
    property var displayedPoints: []
    property var overlaySeries: []
    property var peaks: []

    function canvasColor() {
        if (!page)
            return DpTheme.background
        if (page.bg === "black")
            return DpTheme.panelDark
        if (page.bg === "white")
            return DpTheme.white
        return DpTheme.background
    }

    function axisColor() {
        return page && page.bg === "black" ? DpTheme.axisDark : DpTheme.textMuted
    }

    function parallelPanels() {
        if (!page || !dataset)
            return []
        var out = [{
            key: page.fileId,
            title: baseFile ? baseFile.name : qsTr("当前数据"),
            ds: dataset,
            points: displayedPoints,
            color: DpTheme.primary
        }]
        for (var i = 0; i < page.parallelFiles.length; ++i) {
            var f = DataProcessingService.fileById(page.parallelFiles[i])
            if (!f)
                continue
            var ds = DataProcessingService.buildDataset(f)
            out.push({ key: f.id, title: f.name, ds: ds, points: ds.points, color: DpTheme.dataAccent })
        }
        return out
    }

    Rectangle {
        anchors.fill: parent
        color: root.canvasColor()
    }

    Loader {
        anchors.fill: parent
        anchors.margins: DpMetrics.canvasMargin
        sourceComponent: root.page && root.page.parallelFiles.length > 0 ? parallelComponent : singleComponent
    }

    Component {
        id: singleComponent

        DpLinePlot {
            anchors.fill: parent
            title: root.page ? root.page.title : ""
            points: root.displayedPoints
            overlays: root.overlaySeries
            peaks: root.peaks
            xLabel: root.dataset ? root.dataset.xLabel : ""
            yLabel: root.dataset ? root.dataset.yLabel : ""
            plotBackground: root.canvasColor()
            axisColor: root.axisColor()
            grid: root.page ? root.page.options.grid : true
            markers: root.page ? root.page.options.markers : false
            legend: root.page ? root.page.options.legend : true
            lineWidth: root.page ? root.page.options.lineWidth : 1.8
            fontSize: root.page ? root.page.fontSize : DpTypography.defaultPlotFont
        }
    }

    Component {
        id: parallelComponent

        GridView {
            id: grid
            clip: true
            cellWidth: Math.max(DpMetrics.parallelMinWidth, width / (root.parallelPanels().length <= 4 ? 2 : 3))
            cellHeight: Math.max(DpMetrics.parallelMinHeight, height / Math.ceil(root.parallelPanels().length / (root.parallelPanels().length <= 4 ? 2 : 3)))
            model: root.parallelPanels()

            delegate: Item {
                required property var modelData
                width: grid.cellWidth
                height: grid.cellHeight

                DpLinePlot {
                    anchors.fill: parent
                    anchors.margins: DpMetrics.parallelPlotMargin
                    title: modelData.title
                    points: modelData.points
                    xLabel: modelData.ds.xLabel
                    yLabel: modelData.ds.yLabel
                    lineColor: modelData.color
                    plotBackground: root.canvasColor()
                    axisColor: root.axisColor()
                    grid: root.page ? root.page.options.grid : true
                    markers: root.page ? root.page.options.markers : false
                    legend: false
                    lineWidth: root.page ? root.page.options.lineWidth : 1.8
                    fontSize: root.page ? root.page.fontSize - 1 : DpTypography.smallPlotFont
                }
            }
        }
    }
}
