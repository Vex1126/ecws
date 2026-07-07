pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

ColumnLayout {
    id: plotSectionRoot

    required property var host

    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 10

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        Label {
            text: qsTr("已拟合电路")
            color: Theme.textPrimary
            font.pixelSize: 13
            font.weight: Font.Medium
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: host.circuitPreviewHeight
            radius: Theme.radiusMedium
            color: "#FFFFFF"
            border.color: "#DCE3EB"
            border.width: 1

            ScrollView {
                id: fitCircuitScroll
                anchors.fill: parent
                anchors.margins: 8
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                Loader {
                    id: circuitPreviewLoader
                    width: fitCircuitScroll.availableWidth
                    height: circuitPreviewLoader.item
                           ? circuitPreviewLoader.item.scrollContentHeight
                           : fitCircuitScroll.availableHeight
                    active: host.circuitPanelLoaded
                    sourceComponent: circuitPreviewComponent
                }
            }

            Component {
                id: circuitPreviewComponent
                EisCircuitPreview {
                    width: fitCircuitScroll.availableWidth
                    viewportMinWidth: fitCircuitScroll.availableWidth
                    viewportMinHeight: fitCircuitScroll.availableHeight
                    height: scrollContentHeight
                    cdc: host.circuitPreviewCdcText
                    suspendPaint: host.uiBlocked
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Theme.radiusMedium
        color: "#FFFFFF"
        border.color: "#DCE3EB"
        border.width: 1

        Item {
            anchors.fill: parent
            anchors.margins: 8

            EisPlotPanel {
                id: fitPlotPanel
                anchors.fill: parent
                theme: host.theme
                rows: host.plotDataRowsCached
                overlayRows: host.plotOverlayRows
                overlayMarkerRows: host.plotOverlayMarkerRows
                fittingMode: true
                overlayLegend: qsTr("拟合")
                includeResidualsTab: host.showResidualsTab
                showFrequency: false
                plotDataReady: host.plotDataReady
                showLegend: host.showPlotLegend
                suspendPaint: host.uiBlocked
                maxPlotPoints: host.maxPlotPoints
                emptyPlotMessage: host.displayedPlotEmptyMessage
                Component.onCompleted: {
                    host.heavyLog("plotPanel Component.onCompleted rows=" + rows.length
                                 + " overlay=" + overlayRows.length + " ready=" + plotDataReady)
                }
                onPlotDataReadyChanged: {
                    if (plotDataReady)
                        host.heavyLog("plotPanel plotDataReady=true")
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10
                visible: !fitPlotPanel.hasPlotData
                width: Math.min(parent.width - 32, 280)

                SVG {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    iconName: host.uiBlocked ? "activity" : "lineChart"
                    iconColor: Theme.textDisabled
                    strokeWidth: 1.5
                }

                Label {
                    Layout.fillWidth: true
                    text: host.hasFitResult && !host.plotDataReady
                          ? qsTr("正在加载图表…")
                          : host.displayedPlotEmptyMessage
                    color: host.uiBlocked ? Theme.textSecondary : Theme.textDisabled
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
