import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.EIS 1.0
import "components" as EisComp
import "dataset" as EisDatasetMod
import "fitting" as EisFittingMod
import "simulation" as EisSimulationMod

Item {
    id: root
    anchors.fill: parent

    readonly property color bgDark: "#2a2a2a"
    readonly property color panelBg: "#333333"
    readonly property color tabActive: "#7a3838"
    readonly property color tabInactive: "#4a4a4a"
    readonly property color borderColor: "#1a1a1a"
    readonly property color textPrimary: "#f0f0f0"
    readonly property color textMuted: "#b8b8b8"

    property var activeRows: EisService.spectrumRows
    property var dataSetSummaries: EisService.dataSetSummaries
    property int currentMainTabIndex: 0
    property bool fittingTabLoaded: false

    function dataSetIndexForUuid(uuid) {
        for (var i = 0; i < dataSetSummaries.length; ++i) {
            if (dataSetSummaries[i].uuid === uuid)
                return i
        }
        return -1
    }

    Component {
        id: datasetPageComponent
        EisDatasetMod.EisDatasetPage {
            theme: root
            rows: root.activeRows
            dataSetSummaries: root.dataSetSummaries
            activeDataSetUuid: EisService.activeDataSetUuid
            busy: EisService.busy
            onDeleteRequested: function(uuid) { EisService.deleteDataSet(uuid) }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
            onLabelEdited: function(uuid, label) { EisService.renameDataSet(uuid, label) }
            onPointMaskToggled: function(index, hidden) {
                EisService.toggleDataPoint(index, hidden)
            }
        }
    }

    property var _cachedDefaultFitSettings: ({})
    property var _cachedFitOverlayRows: []
    property var _cachedFitStatistics: ""
    property var _cachedFitSummaries: []
    property var _cachedActiveFitResult: ({})
    property var _cachedDataRowsForFit: []
    property var _cachedDataSetSummariesForFit: []
    property string _cachedActiveDataSetUuid: ""
    property string _cachedActiveFitUuid: ""
    property bool _cachedBusy: false
    property bool _fitCacheRefreshScheduled: false

    function refreshFitPageCaches() {
        if (_fitCacheRefreshScheduled)
            return
        _fitCacheRefreshScheduled = true
        Qt.callLater(function() {
            root._fitCacheRefreshScheduled = false
            root._cachedDataSetSummariesForFit = EisService.dataSetSummaries
            root._cachedDataRowsForFit = EisService.spectrumRows
            root._cachedFitSummaries = EisService.fitSummaries
            root._cachedActiveFitResult = EisService.activeFitResult
            root._cachedActiveDataSetUuid = EisService.activeDataSetUuid
            root._cachedActiveFitUuid = EisService.activeFitUuid
            root._cachedBusy = EisService.busy
            var fit = root._cachedActiveFitResult
            root._cachedFitOverlayRows = fit && fit.rows ? fit.rows : []
            root._cachedFitStatistics = fit && fit.statisticsText ? String(fit.statisticsText) : ""
        })
    }

    Connections {
        target: EisService
        function onActiveFitChanged() {
            if (root.currentMainTabIndex === 1)
                root.refreshFitPageCaches()
        }
        function onFitsChanged() {
            if (root.currentMainTabIndex === 1)
                root.refreshFitPageCaches()
        }
        function onSpectrumRowsChanged() {
            if (root.currentMainTabIndex === 1)
                root.refreshFitPageCaches()
        }
        function onActiveDataSetChanged() {
            if (root.currentMainTabIndex === 1)
                root.refreshFitPageCaches()
        }
        function onBusyChanged() {
            if (root.currentMainTabIndex === 1)
                root._cachedBusy = EisService.busy
        }
        function onFitFinished() {
            root.refreshFitPageCaches()
        }
    }

    Timer {
        id: fitTabDeferTimer
        interval: 400
        repeat: false
        onTriggered: root.fittingTabLoaded = true
    }

    Component.onCompleted: Qt.callLater(function() {
        if (EisService.dataSetSummaries.length === 0)
            EisService.initDemoDataSet()
        root._cachedDefaultFitSettings = EisService.defaultFitSettings()
        root.refreshFitPageCaches()
    })

    Component {
        id: fittingPageComponent
        EisFittingMod.EisFittingPage {
            theme: root
            dataRows: root._cachedDataRowsForFit
            dataSetSummaries: root._cachedDataSetSummariesForFit
            fitSummaries: root._cachedFitSummaries
            activeDataSetUuid: root._cachedActiveDataSetUuid
            activeFitUuid: root._cachedActiveFitUuid
            activeFitResult: root._cachedActiveFitResult
            busy: root._cachedBusy
            fitRows: root._cachedFitOverlayRows
            defaultSettings: root._cachedDefaultFitSettings
            fitStatistics: root._cachedFitStatistics
            onPerformFitRequested: function(settings) {
                Qt.callLater(function() {
                    EisService.performFit(settings)
                })
            }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
            onFitResultSelected: function(uuid) { EisService.selectFitResult(uuid) }
            onDeleteFitRequested: function(uuid) {
                EisService.deleteFitResult(uuid)
                root.refreshFitPageCaches()
            }
            onApplyFitSettingsRequested: function(settings) {
                EisService.applyFitSettings(settings)
                root.refreshFitPageCaches()
            }
        }
    }

    Component {
        id: simulationPageComponent
        EisSimulationMod.EisSimulationPage {
            theme: root
            dataRows: root.activeRows
            dataSetSummaries: root.dataSetSummaries
            simulationSummaries: EisService.simulationSummaries
            activeDataSetUuid: EisService.activeDataSetUuid
            activeSimulationResult: EisService.activeSimulationResult
            busy: EisService.busy
            simulationRows: {
                var sim = EisService.activeSimulationResult
                return sim && sim.rows ? sim.rows : []
            }
            defaultSettings: EisService.defaultSimulationSettings()
            onPerformSimulationRequested: function(settings) { EisService.performSimulation(settings) }
            onDataSetSelected: function(uuid) { EisService.selectDataSet(uuid) }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 44

                EisComp.EisUnderlineTabBar {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    tabs: [qsTr("数据集"), qsTr("拟合"), qsTr("仿真")]
                    currentIndex: root.currentMainTabIndex
                    onTabClicked: function(index) {
                        root.currentMainTabIndex = index
                        if (index === 1) {
                            root.refreshFitPageCaches()
                            if (!root.fittingTabLoaded)
                                fitTabDeferTimer.restart()
                        } else {
                            root.fittingTabLoaded = false
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Loader {
                    anchors.fill: parent
                    active: root.currentMainTabIndex === 0
                    sourceComponent: datasetPageComponent
                }

                Loader {
                    anchors.fill: parent
                    active: root.currentMainTabIndex === 1 && root.fittingTabLoaded
                    sourceComponent: fittingPageComponent
                }

                Loader {
                    anchors.fill: parent
                    active: root.currentMainTabIndex === 2
                    sourceComponent: simulationPageComponent
                }
            }
        }
    }
}
