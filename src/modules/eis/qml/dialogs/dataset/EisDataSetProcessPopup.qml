import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

/**
 * DearEIS-style process popup shell: title bar + left sidebar + right plot preview.
 */
Popup {
    id: root

    parent: popupParent || Overlay.overlay

    required property string dialogTitle
    property var popupParent: null
    property bool showPlot: true
    property alias sidebarContent: sidebarLoader.sourceComponent
    property alias footerContent: footerLoader.sourceComponent

    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    readonly property int shellWidth: Math.min(960, hostWidth - 48)
    readonly property int shellHeight: Math.min(640, hostHeight - 48)
    readonly property real hostWidth: popupParent ? popupParent.width : 960
    readonly property real hostHeight: popupParent ? popupParent.height : 640

    width: shellWidth
    height: shellHeight
    x: popupParent ? Math.round((popupParent.width - width) / 2) : 0
    y: popupParent ? Math.round((popupParent.height - height) / 2) : 0

    Overlay.modal: Rectangle { color: "#99000000" }

    background: Rectangle {
        color: "#FFFFFF"
        border.color: "#DCE3EB"
        border.width: 1
        radius: 8
    }

    property var previewRows: []
    property var previewOverlayRows: []
    property string previewOverlayLegend: qsTr("结果")
    property bool previewUseAdmittance: false
    /** When true, connect spectrum points (dataset tab style). */
    property bool plotDataSetMode: false

    contentItem: ColumnLayout {
        spacing: 0

        EisDialogHeader {
            Layout.fillWidth: true
            title: root.dialogTitle
            onCloseClicked: root.close()
        }

        EisDialogSeparator { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Item {
                Layout.preferredWidth: 300
                Layout.fillHeight: true
                Loader {
                    id: sidebarLoader
                    anchors.fill: parent
                    anchors.margins: 12
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: "#E2E8F0"
            }

            EisPlotPanel {
                id: previewPlot
                visible: root.showPlot
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 8
                dataSetMode: root.plotDataSetMode
                plotDataReady: root.previewRows.length > 0 || root.previewOverlayRows.length > 0
                rows: root.previewRows
                overlayRows: root.previewOverlayRows
                overlayLegend: root.previewOverlayLegend
                showLegend: root.previewOverlayRows.length > 0 || root.previewRows.length > 0
                includeResidualsTab: false
                showFrequency: true
                useAdmittance: root.previewUseAdmittance
                emptyPlotMessage: qsTr("选择数据集或参数以预览")
            }
        }

        EisDialogSeparator { Layout.fillWidth: true }

        Loader {
            id: footerLoader
            Layout.fillWidth: true
            Layout.preferredHeight: active ? item.implicitHeight + 24 : 0
        }
    }

    onPreviewRowsChanged: Qt.callLater(function() {
        if (visible)
            previewPlot.plotCanvas.requestPaint()
    })
    onPreviewOverlayRowsChanged: Qt.callLater(function() {
        if (visible)
            previewPlot.plotCanvas.requestPaint()
    })
    onPreviewUseAdmittanceChanged: Qt.callLater(function() {
        if (visible)
            previewPlot.plotCanvas.requestPaint()
    })

    onOpened: previewPlot.plotCanvas.requestPaint()
}
