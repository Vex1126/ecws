import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import "plot"

Rectangle {
    id: root

    property var theme: null
    property var rows: []
    property var overlayRows: []
    /** Fitted spectrum at measurement frequencies (DearEIS fit marker series). */
    property var overlayMarkerRows: []
    property string overlayLegend: qsTr("拟合")
    property bool showFrequency: true
    property bool includeResidualsTab: false
    /** DearEIS DataSetsTab: always show spectrum when rows exist; fitting uses plotDataReady gate. */
    property bool dataSetMode: false
    property bool plotDataReady: false
    property string emptyPlotMessage: qsTr("执行拟合后显示图表")
    /** When true, draw series legend on the plot canvas. */
    property bool showLegend: true
    /** Hide measured/data series while retaining simulation overlays. */
    property bool showDataSeries: true
    /** DearEIS fitting presentation: hollow data markers and fit curves. */
    property bool fittingMode: false
    property int currentTabIndex: 0
    /** Cap points painted per series; 0 = draw all points. */
    property int maxPlotPoints: 0
    /** When true, plot Y = 1/Z instead of Z (DearEIS Parameters admittance toggle). */
    property bool useAdmittance: false
    /** DearEIS Adjust limits — auto-fit axes when data changes. */
    property bool adjustLimitsAuto: true
    property bool showAdmittanceControl: true

    readonly property bool hasPlotData: dataSetMode ? (rows.length > 0) : plotDataReady

    function colorLuminance(c) {
        return c.r * 0.299 + c.g * 0.587 + c.b * 0.114
    }

    /** Checkbox labels sit on the light plot surface — darker than parent theme when theme is light-on-dark. */
    readonly property color controlLabelColor: {
        var base = (theme && theme.textPrimary !== undefined) ? theme.textPrimary : Theme.textPrimary
        if (colorLuminance(base) > 0.55)
            return Theme.inputTextColor
        return Qt.darker(base, 1.18)
    }

    function plotRow(row) {
        if (!useAdmittance || !row)
            return row
        var re = Number(row.re || 0)
        var imZ = -Number(row.negIm || 0)
        var den = re * re + imZ * imZ
        if (den < 1e-30)
            return row
        var yre = re / den
        var yim = -imZ / den
        var mod = Math.sqrt(yre * yre + yim * yim)
        var phase = Math.atan2(yim, yre) * 180 / Math.PI
        return {
            freq: row.freq,
            re: yre,
            // DearEIS plots Im(Y), while impedance plots -Im(Z).
            negIm: yim,
            mod: mod,
            // DearEIS plots Phase(Y), while impedance plots -Phase(Z).
            negPhase: phase,
            hidden: row.hidden,
            index: row.index
        }
    }

    /**
     * Simulation tab: Bode/Real&imag Y axes follow overlay (sim line) only so
     * measured data cannot compress the theoretical curve.
     */
    property bool overlayDrivesYAxis: false
    /** When > 0 with overlayFreqMaxHz, Bode/Real&imag X uses simulation settings (Hz). */
    property real overlayFreqMinHz: 0
    property real overlayFreqMaxHz: 0

    /** When true, skip Canvas repaints (fitting busy / panel teardown). */
    property bool suspendPaint: false

    property bool _paintScheduled: false
    property bool _inPaint: false
    property bool _heavyPaintLogged: false
    property string _hoveredFreqText: ""
    property real _hoverTooltipX: 0
    property real _hoverTooltipY: 0

    readonly property real nyquistHitRadius: 12
    /** Per-tab plot view (zoom/pan), keyed by tabKind(). */
    property var _plotViewStates: ({})
    property bool _plotPanning: false
    property real _plotPanLastX: 0
    property real _plotPanLastY: 0
    readonly property real plotZoomMinSpanFactor: 0.08
    readonly property real plotZoomMaxSpanFactor: 12

    property alias axisLogic: _axisLogic
    property alias paintLogic: _paintLogic
    property alias dataLogic: _dataLogic
    property alias plotCanvas: _canvasArea.plotCanvas
    property alias paintCoalesceTimer: _paintCoalesceTimer

    EisPlotPanelAxisLogic {
        id: _axisLogic
        panel: root
    }

    EisPlotPanelPaintLogic {
        id: _paintLogic
        panel: root
    }

    EisPlotPanelDataLogic {
        id: _dataLogic
        panel: root
    }

    readonly property var plotTabs: includeResidualsTab
        ? ["Nyquist", "Bode", qsTr("Real & imag."), "Residuals"]
        : ["Nyquist", "Bode", qsTr("Real & imag.")]

    Timer {
        id: _paintCoalesceTimer
        interval: 16
        repeat: false
        onTriggered: {
            if (root.suspendPaint || !root.hasPlotData)
                return
            root.plotCanvas.requestPaint()
        }
    }

    color: "#FFFFFF"
    border.color: "#E2E8F0"
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 44

            EisUnderlineTabBar {
                anchors.fill: parent
                tabs: root.plotTabs
                currentIndex: root.currentTabIndex
                onTabClicked: function(index) { root.currentTabIndex = index }
            }
        }

        EisPlotCanvasArea {
            id: _canvasArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            panel: root
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            Layout.leftMargin: 12
            CheckBox {
                id: showLegendCheck
                visible: root.hasPlotData
                checked: root.showLegend
                onToggled: root.showLegend = checked
                text: qsTr("显示图例")
                contentItem: Label {
                    text: parent.text
                    color: root.controlLabelColor
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: parent.indicator.width + 6
                    verticalAlignment: Text.AlignVCenter
                }
            }
            CheckBox {
                id: showFreqCheck
                visible: root.dataLogic.tabKind() === "nyquist"
                checked: root.showFrequency
                onToggled: root.showFrequency = checked
                text: qsTr("显示频率")
                contentItem: Label {
                    text: parent.text
                    color: root.controlLabelColor
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: parent.indicator.width + 6
                    verticalAlignment: Text.AlignVCenter
                }
            }
            CheckBox {
                id: admittanceCheck
                visible: root.hasPlotData && root.showAdmittanceControl
                checked: root.useAdmittance
                onToggled: root.useAdmittance = checked
                text: qsTr("导纳 Y")
                contentItem: Label {
                    text: parent.text
                    color: root.controlLabelColor
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: parent.indicator.width + 6
                    verticalAlignment: Text.AlignVCenter
                }
            }
            Item { Layout.fillWidth: true }
        }
    }
}
