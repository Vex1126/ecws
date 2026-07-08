import QtQuick
import QtQuick.Controls
import qtbase

Item {
    id: canvasArea

    /** @see EisPlotPanel root */
    required property var panel

    property alias plotCanvas: plotCanvas

    Canvas {
        id: plotCanvas
        anchors.fill: parent
        anchors.margins: 8
        antialiasing: true

        onPaint: {
            if (panel.suspendPaint)
                return
            var firstLoggedPaint = !panel._heavyPaintLogged
            if (!panel._heavyPaintLogged) {
                panel._heavyPaintLogged = true
                console.warn("[EIS heavy] plotPanel onPaint enter")
            }
            panel.paintLogic.executePlotPaint(plotCanvas)
            if (firstLoggedPaint)
                console.warn("[EIS heavy] plotPanel onPaint exit")
        }

        Connections {
            target: panel
            function onRowsChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
                panel.dataLogic.clearNyquistHover()
                panel.dataLogic.schedulePaint()
            }
            function onOverlayRowsChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
                panel.dataLogic.schedulePaint()
            }
            function onOverlayFreqMinHzChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
            }
            function onOverlayFreqMaxHzChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
            }
            function onOverlayDrivesYAxisChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
            }
            function onHasPlotDataChanged() { panel.dataLogic.schedulePaint() }
            function onPlotDataReadyChanged() { panel.dataLogic.schedulePaint() }
            function onDataSetModeChanged() { panel.dataLogic.schedulePaint() }
            function onSuspendPaintChanged() {
                if (!panel.suspendPaint)
                    panel.dataLogic.schedulePaint()
            }
        }
        Connections {
            target: panel
            function onCurrentTabIndexChanged() {
                panel.axisLogic.endPlotPan()
                panel.dataLogic.clearNyquistHover()
                panel.dataLogic.schedulePaint()
            }
            function onUseAdmittanceChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
                panel.dataLogic.schedulePaint()
            }
            function onAdjustLimitsAutoChanged() {
                if (panel.adjustLimitsAuto)
                    panel.axisLogic.resetAllPlotViews()
                panel.dataLogic.schedulePaint()
            }
            function onShowLegendChanged() { panel.dataLogic.schedulePaint() }
            function onShowFrequencyChanged() { panel.dataLogic.clearNyquistHover() }
        }
    }

    MouseArea {
        id: plotMouse
        anchors.fill: plotCanvas
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        enabled: panel.hasPlotData
        cursorShape: panel._plotPanning ? Qt.ClosedHandCursor
                                           : (containsMouse ? Qt.OpenHandCursor : Qt.ArrowCursor)
        onPressed: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                panel.axisLogic.beginPlotPan(mouse.x, mouse.y)
                mouse.accepted = true
            }
        }
        onPositionChanged: function(mouse) {
            if (panel._plotPanning) {
                var dx = mouse.x - panel._plotPanLastX
                var dy = mouse.y - panel._plotPanLastY
                panel._plotPanLastX = mouse.x
                panel._plotPanLastY = mouse.y
                panel.axisLogic.applyPlotPanDelta(panel.dataLogic.tabKind(), dx, dy)
                mouse.accepted = true
                return
            }
            if (panel.showFrequency && panel.dataLogic.tabKind() === "nyquist")
                panel.dataLogic.updateNyquistHover(mouse.x, mouse.y)
        }
        onReleased: function(mouse) {
            if (mouse.button === Qt.LeftButton)
                panel.axisLogic.endPlotPan()
        }
        onCanceled: panel.axisLogic.endPlotPan()
        onExited: {
            panel.axisLogic.endPlotPan()
            panel.dataLogic.clearNyquistHover()
        }
        onWheel: function(wheel) {
            panel.axisLogic.applyPlotWheelZoom(wheel.x, wheel.y, wheel.angleDelta.y)
            wheel.accepted = true
        }
    }

    Rectangle {
        id: freqHoverTip
        visible: panel._hoveredFreqText.length > 0
        z: 2
        width: freqHoverLabel.implicitWidth + 12
        height: freqHoverLabel.implicitHeight + 8
        x: Math.min(Math.max(4, panel._hoverTooltipX), canvasArea.width - width - 4)
        y: Math.min(Math.max(4, panel._hoverTooltipY), canvasArea.height - height - 4)
        radius: 4
        color: "#F8FAFC"
        border.color: "#C5D0DC"
        border.width: 1
        opacity: 0.96

        Label {
            id: freqHoverLabel
            anchors.centerIn: parent
            text: panel._hoveredFreqText
            color: Theme.textPrimary
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
