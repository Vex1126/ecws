import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.DataProcessing 1.0

Rectangle {
    id: root
    color: DpTheme.card
    border.color: DpTheme.border
    border.width: DpMetrics.spacingNone

    signal tabChanged(string tabId)
    property var page: null
    property var file: null
    property var dataset: null
    property var displayedPoints: []
    property var peaks: []

    function activeTab() {
        return page ? page.infoTab : "results"
    }

    function setTab(tabId) {
        if (page)
            tabChanged(tabId)
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: DpMetrics.dividerSize
        color: DpTheme.border
    }

    Rectangle {
        id: tabBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: DpMetrics.infoTabHeight
        color: DpTheme.card

        Row {
            anchors.fill: parent

            Repeater {
                model: [
                    { id: "table", label: qsTr("表格数据") },
                    { id: "params", label: qsTr("参数说明") },
                    { id: "results", label: qsTr("实验结果") }
                ]

                delegate: Rectangle {
                required property var modelData
                width: tabBar.width / 3
                height: tabBar.height
                color: DpTheme.card

                Label {
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.activeTab() === modelData.id ? DpTheme.primary : DpTheme.textMuted
                    font.pixelSize: DpTypography.body
                }
                Rectangle {
                    visible: root.activeTab() === modelData.id
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: DpMetrics.indicatorSize
                    color: DpTheme.primary
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setTab(modelData.id)
                }
            }
        }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabBar.bottom
        height: DpMetrics.dividerSize
        color: DpTheme.border
    }

    Loader {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabBar.bottom
        anchors.topMargin: DpMetrics.dividerSize
        anchors.bottom: parent.bottom
        sourceComponent: root.activeTab() === "table" ? tableComponent
                       : root.activeTab() === "params" ? paramsComponent : resultsComponent
    }

    Component {
        id: tableComponent

        Flickable {
            clip: true
            contentWidth: width
            contentHeight: tableColumn.implicitHeight
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: tableColumn
                width: parent.width

                Rectangle {
                    width: parent.width
                    height: DpMetrics.tableHeaderHeight
                    color: DpTheme.muted
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: DpMetrics.spacingLg
                        anchors.rightMargin: DpMetrics.spacingLg
                        Label { text: "#"; color: DpTheme.textMuted; font.pixelSize: DpTypography.bodySmall; Layout.preferredWidth: DpMetrics.tableIndexWidth }
                        Label { text: root.dataset ? root.dataset.xLabel.split(" ")[0] : "x"; color: DpTheme.textMuted; font.pixelSize: DpTypography.bodySmall; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                        Label { text: root.dataset ? root.dataset.yLabel.split(" ")[0] : "y"; color: DpTheme.textMuted; font.pixelSize: DpTypography.bodySmall; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                    }
                }

                Repeater {
                    model: Math.ceil(root.displayedPoints.length / 4)

                    delegate: Rectangle {
                        required property int index
                        width: tableColumn.width
                        height: DpMetrics.tableRowHeight
                        color: index % 2 ? DpTheme.rowAlt : DpTheme.card
                        property var point: root.displayedPoints[index * 4] || { x: 0, y: 0 }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: DpMetrics.spacingLg
                            anchors.rightMargin: DpMetrics.spacingLg
                            Label { text: String(index * 4); color: DpTheme.textMuted; font.pixelSize: DpTypography.bodySmall; Layout.preferredWidth: DpMetrics.tableIndexWidth }
                            Label { text: Number(parent.parent.point.x).toFixed(3); color: DpTheme.text; font.pixelSize: DpTypography.bodySmall; font.family: DpTypography.monoFamily; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                            Label { text: Number(parent.parent.point.y).toFixed(3); color: DpTheme.text; font.pixelSize: DpTypography.bodySmall; font.family: DpTypography.monoFamily; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: paramsComponent
        DpKeyValueList {
            title: root.file ? root.file.methodName : ""
            rows: root.dataset ? root.dataset.params : []
        }
    }

    Component {
        id: resultsComponent
        Flickable {
            clip: true
            contentWidth: width
            contentHeight: resultsColumn.implicitHeight + DpMetrics.pageMargin
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: resultsColumn
                width: parent.width
                padding: DpMetrics.spacingLg
                spacing: DpMetrics.spacingNone

                DpKeyValueList {
                    width: parent.width - DpMetrics.pageMargin
                    title: ""
                    rows: root.dataset ? root.dataset.results : []
                }

                Label {
                    visible: root.page && root.page.manualResults.length > 0
                    text: qsTr("手动结果")
                    color: DpTheme.accent
                    font.pixelSize: DpTypography.caption
                    topPadding: DpMetrics.spacingMd
                    bottomPadding: DpMetrics.spacingXxs
                }
                DpKeyValueList {
                    visible: root.page && root.page.manualResults.length > 0
                    width: parent.width - DpMetrics.pageMargin
                    title: ""
                    rows: root.page ? root.page.manualResults : []
                }

                Label {
                    visible: root.peaks.length > 0
                    text: qsTr("峰型分析")
                    color: DpTheme.primary
                    font.pixelSize: DpTypography.caption
                    topPadding: DpMetrics.spacingMd
                    bottomPadding: DpMetrics.spacingXxs
                }
                Repeater {
                    model: root.peaks
                    delegate: DpKeyValueList {
                        required property var modelData
                        width: resultsColumn.width - DpMetrics.pageMargin
                        title: ""
                        rows: [
                            { label: modelData.kind === "max" ? qsTr("氧化峰电位") : qsTr("还原峰电位"), value: Number(modelData.x).toFixed(3) + " V" },
                            { label: qsTr("峰电流"), value: Number(modelData.y).toFixed(2) + " μA" }
                        ]
                    }
                }
            }
        }
    }
}
